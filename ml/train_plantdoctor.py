"""PlantDoctor AI - entraînement du classifieur de feuilles (3 catégories).

Dataset : PlantVillage (Hughes & Salathé, 2015), images "raw/color" du dépôt
https://github.com/spMohanty/PlantVillage-Dataset (licence CC BY-SA 3.0).

Les 38 classes d'origine (plante + maladie) sont regroupées en 3 catégories
DESCRIPTIVES, identiques à celles de l'application :
  - saine        : toutes les classes "*___healthy"
  - taches       : maladies qui produisent des taches visibles
  - jaunissement : maladies dont le symptôme dominant est un jaunissement
Pas de catégorie « autre » (ce n'est pas une feuille) : l'application le
vérifie déjà AVANT le modèle, avec Google ML Kit Image Labeling
(lib/services/mlkit_leaf_detector.dart).

Modèle : MobileNetV2 pré-entraîné sur ImageNet (transfer learning),
tête de classification entraînée puis fine-tuning des dernières couches.
Export : TFLite (float16) + labels.txt + metrics.json + test_predictions.csv
+ holdout_predictions.csv (test indépendant, --holdout).

Usage :
  python train_plantdoctor.py --data /chemin/PlantVillage-Dataset/raw/color \
      --out export \
      [--extra mes_photos]   # optionnel : vos photos, un sous-dossier par catégorie
"""
import argparse
import csv
import json
import os
import random
import time

import numpy as np
import tensorflow as tf

CATEGORIES = ["saine", "taches", "jaunissement"]
IMG_EXT = (".jpg", ".jpeg", ".png")

# Classe PlantVillage -> catégorie descriptive de l'application
CLASS_MAP = {
    # --- saine ---
    "Apple___healthy": "saine",
    "Blueberry___healthy": "saine",
    "Cherry_(including_sour)___healthy": "saine",
    "Corn_(maize)___healthy": "saine",
    "Grape___healthy": "saine",
    "Peach___healthy": "saine",
    "Pepper,_bell___healthy": "saine",
    "Potato___healthy": "saine",
    "Raspberry___healthy": "saine",
    "Soybean___healthy": "saine",
    "Strawberry___healthy": "saine",
    "Tomato___healthy": "saine",
    # --- taches visibles ---
    "Apple___Apple_scab": "taches",
    "Apple___Black_rot": "taches",
    "Corn_(maize)___Cercospora_leaf_spot Gray_leaf_spot": "taches",
    "Grape___Black_rot": "taches",
    "Grape___Leaf_blight_(Isariopsis_Leaf_Spot)": "taches",
    "Pepper,_bell___Bacterial_spot": "taches",
    "Potato___Early_blight": "taches",
    "Strawberry___Leaf_scorch": "taches",
    "Tomato___Bacterial_spot": "taches",
    "Tomato___Early_blight": "taches",
    "Tomato___Septoria_leaf_spot": "taches",
    "Tomato___Target_Spot": "taches",
    # --- jaunissement ---
    # Avec seulement les 2 premières classes, le modèle apprenait « feuille
    # d'oranger / feuille de tomate enroulée » au lieu de « feuille jaune » :
    # une feuille jaunie d'une autre plante sortait en « taches ». On ajoute
    # donc d'autres maladies dont le symptôme dominant est un jaunissement
    # (marbrure jaune, plages jaunes, décoloration en points), et --extra
    # permet d'ajouter de vraies photos de feuilles jaunes de toutes espèces.
    "Orange___Haunglongbing_(Citrus_greening)": "jaunissement",
    "Tomato___Tomato_Yellow_Leaf_Curl_Virus": "jaunissement",
    "Tomato___Tomato_mosaic_virus": "jaunissement",
    "Tomato___Spider_mites Two-spotted_spider_mite": "jaunissement",
    "Tomato___Leaf_Mold": "jaunissement",
}

# Dossier --extra : vos propres photos, rangées par catégorie
#   mes_photos/saine/*.jpg   mes_photos/taches/*.jpg
#   mes_photos/jaunissement/*.jpg
# Elles sont rares par rapport à PlantVillage : on les répète --extra-repeat
# fois dans l'entraînement (l'augmentation rend chaque copie différente).
EXTRA = "extra"

IMG_SIZE = 224


def parse_args():
    p = argparse.ArgumentParser()
    p.add_argument("--data", required=True, help="dossier raw/color de PlantVillage")
    p.add_argument("--out", default="export")
    # 5 000 = même taille pour saine, taches et jaunissement.
    # Jaunissement passe de 2 400 à 5 000 vraies images (15 000 images en
    # 224x224 au total : tient dans la mémoire de Colab).
    p.add_argument("--per-category", type=int, default=5000,
                   help="nombre d'images par catégorie (équilibrage)")
    p.add_argument("--all-images", nargs="*", default=[],
                   help="catégories dont on prend TOUTES les images PlantVillage "
                        "(sans la limite --per-category). L'entraînement est "
                        "rééquilibré par des poids de classe.")
    # Époques MAXIMUM : l'arrêt anticipé (EarlyStopping) s'arrête avant si la
    # validation ne progresse plus, et garde les poids de la meilleure époque.
    p.add_argument("--epochs-head", type=int, default=10)
    p.add_argument("--epochs-ft", type=int, default=12)
    p.add_argument("--ft-layers", type=int, default=60,
                   help="nombre de couches de MobileNetV2 dégelées au fine-tuning")
    p.add_argument("--label-smoothing", type=float, default=0.1,
                   help="lissage des étiquettes (0 = désactivé)")
    p.add_argument("--patience", type=int, default=3,
                   help="époques sans progrès de la validation avant l'arrêt")
    p.add_argument("--batch", type=int, default=32)
    p.add_argument("--seed", type=int, default=42)
    p.add_argument("--exclude", nargs="*", default=[],
                   help="fichiers à exclure (ex. images de la galerie de l'app)")
    p.add_argument("--extra", default=None,
                   help="dossier de vos photos, un sous-dossier par catégorie "
                        "(saine, taches, jaunissement)")
    p.add_argument("--extra-repeat", type=int, default=4,
                   help="nombre de répétitions des photos --extra dans l'entraînement")
    p.add_argument("--holdout", type=int, default=1000,
                   help="images PlantVillage par catégorie mises de côté AVANT "
                        "l'entraînement pour un test indépendant (0 = aucun)")
    return p.parse_args()


def extra_pool(extra_dir, cat, rng):
    """Vos photos pour une catégorie (dossier extra_dir/cat, parcouru récursivement)."""
    if not extra_dir:
        return []
    d = os.path.join(extra_dir, cat)
    if not os.path.isdir(d):
        return []
    imgs = sorted(os.path.join(dp, f) for dp, _, fs in os.walk(d)
                  for f in fs if f.lower().endswith(IMG_EXT))
    rng.shuffle(imgs)
    return imgs


def round_robin(pools, quota, caps=None):
    """Prend jusqu'à quota images en alternant entre les classes d'origine
    (pools : classe -> liste, vidée au fur et à mesure). caps : maximum par classe."""
    chosen, taken, idx = [], {c: 0 for c in pools}, 0
    def available(c):
        return pools[c] and (caps is None or taken[c] < caps[c])
    while len(chosen) < quota and any(available(c) for c in pools):
        c = list(pools)[idx % len(pools)]
        if available(c):
            chosen.append((pools[c].pop(), c))
            taken[c] += 1
        idx += 1
    return chosen


def build_file_list(data_dir, per_category, seed, exclude, extra_dir=None,
                    all_images=(), holdout=0, holdout_frac=0.15):
    """Échantillonnage équilibré : chaque catégorie reçoit per_category images,
    réparties le plus équitablement possible entre ses classes d'origine.
    Les photos --extra sont toutes prises, le reste du quota vient des jeux publics.
    Les catégories de all_images prennent toutes les images disponibles.

    AVANT cela, holdout images PlantVillage par catégorie sont mises de côté
    pour le TEST INDÉPENDANT (jamais vues : ni entraînement, ni validation),
    réparties entre toutes les maladies, au plus holdout_frac de chaque maladie
    pour que les petites maladies gardent l'essentiel de leurs images."""
    rng = random.Random(seed)
    exclude = set(exclude)
    files, labels, sources = [], [], []
    h_files, h_labels, h_sources = [], [], []
    for cat_idx, cat in enumerate(CATEGORIES):
        mine = extra_pool(extra_dir, cat, rng)
        for path in mine:
            files.append(path)
            labels.append(cat_idx)
            sources.append(f"{EXTRA}:{cat}")
        if mine:
            print(f"{cat:13s}: {len(mine)} photos à vous (--extra)")
        classes = [c for c, k in CLASS_MAP.items() if k == cat]
        pools = {}
        for c in classes:
            d = os.path.join(data_dir, c)
            if not os.path.isdir(d):
                print(f"[!] classe absente : {c}")
                continue
            imgs = sorted(f for f in os.listdir(d)
                          if f.lower().endswith(IMG_EXT) and f not in exclude)
            rng.shuffle(imgs)
            pools[c] = [os.path.join(d, f) for f in imgs]
        # 1) test indépendant, mis de côté en premier
        if holdout:
            caps = {c: max(1, int(len(p) * holdout_frac)) for c, p in pools.items()}
            for path, c in round_robin(pools, holdout, caps):
                h_files.append(path)
                h_labels.append(cat_idx)
                h_sources.append(c)
        # 2) entraînement / validation / test : "round robin" entre les sous-classes
        quota = float("inf") if cat in all_images else max(per_category - len(mine), 0)
        chosen = round_robin(pools, quota)
        for path, c in chosen:
            files.append(path)
            labels.append(cat_idx)
            sources.append(c)
        n_h = h_labels.count(cat_idx)
        print(f"{cat:13s}: {len(chosen)} images depuis {len(pools)} classes"
              + (f" + {n_h} mises de côté pour le test indépendant" if holdout else ""))
    return ((np.array(files), np.array(labels), np.array(sources)),
            (np.array(h_files), np.array(h_labels, dtype=int), np.array(h_sources)))


def stratified_split(labels, seed, val=0.15, test=0.15):
    rng = np.random.default_rng(seed)
    tr, va, te = [], [], []
    for k in np.unique(labels):
        idx = np.where(labels == k)[0]
        rng.shuffle(idx)
        n_te, n_va = int(len(idx) * test), int(len(idx) * val)
        te += list(idx[:n_te]); va += list(idx[n_te:n_te + n_va]); tr += list(idx[n_te + n_va:])
    return np.array(tr), np.array(va), np.array(te)


def load_images(paths):
    """Charge les images en mémoire (uint8, 224x224) pour accélérer l'entraînement CPU.
    Renvoie aussi un masque : False pour une image illisible (ignorée ensuite)."""
    out = np.zeros((len(paths), IMG_SIZE, IMG_SIZE, 3), dtype=np.uint8)
    ok = np.ones(len(paths), dtype=bool)
    for i, p in enumerate(paths):
        try:
            img = tf.io.decode_image(tf.io.read_file(p), channels=3, expand_animations=False)
            out[i] = tf.image.resize(img, (IMG_SIZE, IMG_SIZE)).numpy().astype(np.uint8)
        except (tf.errors.InvalidArgumentError, tf.errors.NotFoundError):
            ok[i] = False
            print(f"[!] image illisible ignorée : {p}")
        if (i + 1) % 2000 == 0:
            print(f"  {i + 1}/{len(paths)} images chargées")
    return out, ok


def make_ds(x, y, batch, training, seed):
    # On mélange des INDICES, pas les images : avec toutes les images de
    # jaunissement (~20 000 images au total), un tampon de mélange contenant
    # les images elles-mêmes doublerait la mémoire utilisée dans Colab.
    # Étiquettes en « one-hot » (ex. taches = [0, 1, 0]) : nécessaire au
    # lissage des étiquettes (label smoothing).
    xt = tf.convert_to_tensor(x)
    yt = tf.one_hot(tf.convert_to_tensor(y, dtype=tf.int32), len(CATEGORIES))
    ds = tf.data.Dataset.range(len(x))
    if training:
        ds = ds.shuffle(len(x), seed=seed, reshuffle_each_iteration=True)
    ds = ds.batch(batch).map(lambda i: (tf.gather(xt, i), tf.gather(yt, i)))
    return ds.prefetch(tf.data.AUTOTUNE)


def build_model():
    # L'entrée du modèle = pixels RGB bruts [0, 255] (float32).
    # La normalisation MobileNetV2 ([-1, 1]) est faite DANS le modèle,
    # donc l'application Flutter n'a qu'à envoyer les pixels.
    inputs = tf.keras.Input((IMG_SIZE, IMG_SIZE, 3), name="image")
    aug = tf.keras.Sequential([
        tf.keras.layers.RandomFlip("horizontal_and_vertical"),
        tf.keras.layers.RandomRotation(0.15),
        tf.keras.layers.RandomZoom(0.15),
        tf.keras.layers.RandomTranslation(0.1, 0.1),  # feuille pas toujours centrée
        tf.keras.layers.RandomBrightness(0.2, value_range=(0, 255)),
        tf.keras.layers.RandomContrast(0.2),
        # PAS de changement de teinte (hue) : il transformerait le vert en
        # jaune et effacerait la différence saine / jaunissement.
    ], name="augmentation")
    x = aug(inputs)
    x = tf.keras.layers.Rescaling(1 / 127.5, offset=-1, name="normalize")(x)
    base = tf.keras.applications.MobileNetV2(
        input_shape=(IMG_SIZE, IMG_SIZE, 3), include_top=False, weights="imagenet")
    base.trainable = False
    x = base(x, training=False)
    x = tf.keras.layers.GlobalAveragePooling2D()(x)
    x = tf.keras.layers.Dropout(0.3)(x)
    outputs = tf.keras.layers.Dense(len(CATEGORIES), activation="softmax", name="probs")(x)
    return tf.keras.Model(inputs, outputs), base


def evaluate(model, x, y):
    probs = model.predict(x, batch_size=64, verbose=0)
    pred = probs.argmax(1)
    n = len(CATEGORIES)
    cm = np.zeros((n, n), dtype=int)
    for t, p in zip(y, pred):
        cm[t, p] += 1
    per_class = {}
    for i, c in enumerate(CATEGORIES):
        tp = cm[i, i]
        prec = tp / max(cm[:, i].sum(), 1)
        rec = tp / max(cm[i, :].sum(), 1)
        f1 = 2 * prec * rec / max(prec + rec, 1e-9)
        per_class[c] = {"precision": round(float(prec), 4), "recall": round(float(rec), 4),
                        "f1": round(float(f1), 4), "support": int(cm[i, :].sum())}
    # Accuracy équilibrée = moyenne des rappels : plus honnête que l'accuracy
    # quand le test contient beaucoup plus d'images de jaunissement.
    balanced = np.mean([v["recall"] for v in per_class.values() if v["support"]])
    return {"accuracy": round(float((pred == y).mean()), 4),
            "balanced_accuracy": round(float(balanced), 4),
            "confusion_matrix": cm.tolist(), "per_class": per_class}, probs


def accuracy_by_source(pred, y, src):
    """Précision par classe PlantVillage d'origine (utile pour expliquer les limites)."""
    out = {}
    for s in sorted(set(src)):
        m = src == s
        out[str(s)] = {"n": int(m.sum()), "accuracy": round(float((pred[m] == y[m]).mean()), 4)}
    return out


def write_predictions(path, files, src, y, probs):
    """Une ligne par image : fichier, maladie d'origine, vrai, prédit, probabilités."""
    pred = probs.argmax(1)
    with open(path, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["file", "source", "true", "pred", "confidence"]
                   + [f"p_{c}" for c in CATEGORIES])
        for k in range(len(y)):
            w.writerow([files[k], src[k], CATEGORIES[y[k]], CATEGORIES[pred[k]],
                        round(float(probs[k].max()), 4)]
                       + [round(float(v), 4) for v in probs[k]])


def main():
    a = parse_args()
    tf.keras.utils.set_random_seed(a.seed)
    os.makedirs(a.out, exist_ok=True)
    t0 = time.time()

    (files, labels, sources), (h_files, h_labels, h_sources) = build_file_list(
        a.data, a.per_category, a.seed, a.exclude, a.extra, set(a.all_images),
        holdout=a.holdout)
    print("Chargement des images...")
    X, ok = load_images(files)
    X, files, labels, sources = X[ok], files[ok], labels[ok], sources[ok]
    # Stratifié par catégorie ET par origine (vos photos / jeux publics), pour
    # que le test contienne aussi une part de vos photos.
    is_extra = np.char.startswith(sources.astype(str), EXTRA + ":")
    tr, va, te = stratified_split(labels * 2 + is_extra, a.seed)
    n_extra_tr = int(is_extra[tr].sum())
    if n_extra_tr and a.extra_repeat > 1:
        tr = np.concatenate([tr] + [tr[is_extra[tr]]] * (a.extra_repeat - 1))
        print(f"vos photos : {n_extra_tr} en entraînement, répétées x{a.extra_repeat}")
    print(f"train={len(tr)} val={len(va)} test={len(te)}")
    xtr, ytr, xva, yva, xte, yte = X[tr], labels[tr], X[va], labels[va], X[te], labels[te]
    del X  # libère la mémoire : on n'a plus besoin du tableau complet

    # Poids de classe : une catégorie avec plus d'images (jaunissement, toutes
    # ses images) ne doit pas dominer. Chaque catégorie pèse autant au total.
    counts = np.bincount(ytr, minlength=len(CATEGORIES))
    class_weight = {i: float(len(ytr) / (len(CATEGORIES) * n)) for i, n in enumerate(counts) if n}
    print("images d'entraînement par catégorie :",
          {c: int(n) for c, n in zip(CATEGORIES, counts)})
    print("poids de classe :", {CATEGORIES[i]: round(w, 3) for i, w in class_weight.items()})

    model, base = build_model()
    ds_tr = make_ds(xtr, ytr, a.batch, True, a.seed)
    ds_va = make_ds(xva, yva, a.batch, False, a.seed)
    del xtr, xva  # copiés dans les datasets

    # Astuces d'entraînement :
    #  - label smoothing : la cible devient [0.03, 0.93, 0.03] au lieu de
    #    [0, 1, 0]. Le modèle est moins « sûr de lui » à tort, ce qui aide les
    #    feuilles ambiguës (jaune + taches) et rend la confiance plus honnête ;
    #  - EarlyStopping : arrêt quand la validation ne progresse plus, retour
    #    aux poids de la MEILLEURE époque (évite le sur-apprentissage) ;
    #  - ReduceLROnPlateau : taux d'apprentissage divisé par ~3 quand la
    #    validation stagne, pour affiner sans tout casser.
    loss = tf.keras.losses.CategoricalCrossentropy(label_smoothing=a.label_smoothing)
    def callbacks():
        return [tf.keras.callbacks.EarlyStopping(monitor="val_loss", patience=a.patience,
                                                 restore_best_weights=True, verbose=1),
                tf.keras.callbacks.ReduceLROnPlateau(monitor="val_loss", factor=0.3,
                                                     patience=1, min_lr=1e-7, verbose=1)]

    # Étape 1 : tête seule (base gelée)
    model.compile(optimizer=tf.keras.optimizers.Adam(1e-3), loss=loss, metrics=["accuracy"])
    h1 = model.fit(ds_tr, validation_data=ds_va, epochs=a.epochs_head, verbose=2,
                   class_weight=class_weight, callbacks=callbacks())

    # Étape 2 : fine-tuning des --ft-layers dernières couches de MobileNetV2
    base.trainable = True
    for layer in base.layers[:-a.ft_layers]:
        layer.trainable = False
    for layer in base.layers:  # garder les BatchNorm gelées
        if isinstance(layer, tf.keras.layers.BatchNormalization):
            layer.trainable = False
    model.compile(optimizer=tf.keras.optimizers.Adam(2e-5), loss=loss, metrics=["accuracy"])
    h2 = (model.fit(ds_tr, validation_data=ds_va, epochs=a.epochs_ft, verbose=2,
                    class_weight=class_weight, callbacks=callbacks()) if a.epochs_ft else None)

    metrics, probs = evaluate(model, xte, yte)
    print(json.dumps(metrics, indent=2))

    pred = probs.argmax(1)
    by_source = accuracy_by_source(pred, yte, sources[te])
    # Prédictions détaillées du test (une ligne par image) : utilisées par les
    # tests du notebook (erreurs en images, confiance, robustesse).
    write_predictions(os.path.join(a.out, "test_predictions.csv"),
                      files[te], sources[te], yte, probs)

    # TEST INDÉPENDANT : images PlantVillage mises de côté AVANT l'entraînement,
    # réparties entre toutes les maladies (chargées seulement maintenant).
    holdout_report = None
    if len(h_files):
        del ds_tr, ds_va  # libère la mémoire de l'entraînement
        print(f"Test indépendant : chargement de {len(h_files)} images...")
        XH, okh = load_images(h_files)
        XH, h_files, h_labels, h_sources = XH[okh], h_files[okh], h_labels[okh], h_sources[okh]
        h_metrics, h_probs = evaluate(model, XH, h_labels)
        h_metrics["by_source_class"] = accuracy_by_source(h_probs.argmax(1), h_labels, h_sources)
        write_predictions(os.path.join(a.out, "holdout_predictions.csv"),
                          h_files, h_sources, h_labels, h_probs)
        holdout_report = h_metrics
        print("Test indépendant :", json.dumps({k: h_metrics[k] for k in
              ("accuracy", "balanced_accuracy", "per_class")}, indent=2))
        del XH

    # Export TFLite (sans couches d'augmentation : inactives en inférence)
    converter = tf.lite.TFLiteConverter.from_keras_model(model)
    converter.optimizations = [tf.lite.Optimize.DEFAULT]
    converter.target_spec.supported_types = [tf.float16]
    tflite = converter.convert()
    with open(os.path.join(a.out, "plantdoctor_mnv2.tflite"), "wb") as f:
        f.write(tflite)
    with open(os.path.join(a.out, "labels.txt"), "w") as f:
        f.write("\n".join(CATEGORIES) + "\n")

    # Vérification : TFLite donne la même chose que Keras
    interp = tf.lite.Interpreter(model_content=tflite)
    interp.allocate_tensors()
    inp, out = interp.get_input_details()[0], interp.get_output_details()[0]
    agree = 0
    n_check = min(200, len(xte))
    for i in range(n_check):
        interp.set_tensor(inp["index"], xte[i:i + 1].astype(np.float32))
        interp.invoke()
        agree += int(interp.get_tensor(out["index"])[0].argmax() == pred[i])

    report = {
        "model": f"MobileNetV2 (ImageNet) + tête dense, fine-tuning {a.ft_layers} dernières couches",
        "training": {"label_smoothing": a.label_smoothing, "early_stopping_patience": a.patience,
                     "max_epochs_head": a.epochs_head, "max_epochs_ft": a.epochs_ft,
                     "epochs_done": [len(h1.history["loss"]), len(h2.history["loss"]) if h2 else 0],
                     "lr_head": 1e-3, "lr_ft": 2e-5, "reduce_lr_on_plateau": True},
        "dataset": "PlantVillage raw/color (Hughes & Salathé 2015), CC BY-SA 3.0",
        "categories": CATEGORIES,
        "class_map": CLASS_MAP,
        "extra_photos": {c: int((sources == f"{EXTRA}:{c}").sum()) for c in CATEGORIES},
        "extra_repeat": a.extra_repeat,
        "all_images": sorted(a.all_images),
        "train_per_category": {c: int(n) for c, n in zip(CATEGORIES, counts)},
        "class_weight": {CATEGORIES[i]: round(w, 4) for i, w in class_weight.items()},
        "input": {"shape": [1, IMG_SIZE, IMG_SIZE, 3], "dtype": "float32",
                  "range": "pixels RGB bruts 0-255 (normalisation dans le modèle)"},
        "split": {"train": int(len(tr)), "val": int(len(va)), "test": int(len(te))},
        "history": {"head": {k: [round(v, 4) for v in vals] for k, vals in h1.history.items()},
                    "finetune": ({k: [round(v, 4) for v in vals] for k, vals in h2.history.items()} if h2 else {})},
        "test": metrics,
        "test_by_source_class": by_source,
        "holdout_test": holdout_report,
        "tflite_keras_agreement": f"{agree}/{n_check}",
        "tflite_size_mb": round(len(tflite) / 1e6, 2),
        "train_seconds": int(time.time() - t0),
    }
    with open(os.path.join(a.out, "metrics.json"), "w") as f:
        json.dump(report, f, indent=2, ensure_ascii=False)
    print(f"OK - exporté dans {a.out} ({report['tflite_size_mb']} Mo, accord TFLite {agree}/{n_check})")


if __name__ == "__main__":
    main()
