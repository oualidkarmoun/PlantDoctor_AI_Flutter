"""PlantDoctor AI - entraînement du classifieur de feuilles (3 catégories).

Dataset : PlantVillage (Hughes & Salathé, 2015), images "raw/color" du dépôt
https://github.com/spMohanty/PlantVillage-Dataset (licence CC BY-SA 3.0).

Les 38 classes d'origine (plante + maladie) sont regroupées en 3 catégories
DESCRIPTIVES, identiques à celles de l'application :
  - saine        : toutes les classes "*___healthy"
  - taches       : maladies qui produisent des taches visibles
  - jaunissement : maladies dont le symptôme dominant est un jaunissement

Modèle : MobileNetV2 pré-entraîné sur ImageNet (transfer learning),
tête de classification entraînée puis fine-tuning des dernières couches.
Export : TFLite (float16) + class_labels.txt + model_metrics.json.

Usage :
  python train_plantdoctor.py --data /chemin/PlantVillage-Dataset/raw/color --out export
"""
import argparse
import json
import os
import random
import time

import numpy as np
import tensorflow as tf

CATEGORIES = ["saine", "taches", "jaunissement"]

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
    "Orange___Haunglongbing_(Citrus_greening)": "jaunissement",
    "Tomato___Tomato_Yellow_Leaf_Curl_Virus": "jaunissement",
}

IMG_SIZE = 224


def parse_args():
    p = argparse.ArgumentParser()
    p.add_argument("--data", required=True, help="dossier raw/color de PlantVillage")
    p.add_argument("--out", default="export")
    p.add_argument("--per-category", type=int, default=2400,
                   help="nombre d'images par catégorie (équilibrage)")
    p.add_argument("--epochs-head", type=int, default=6)
    p.add_argument("--epochs-ft", type=int, default=3)
    p.add_argument("--batch", type=int, default=32)
    p.add_argument("--seed", type=int, default=42)
    p.add_argument("--exclude", nargs="*", default=[],
                   help="fichiers à exclure (ex. images de la galerie de l'app)")
    return p.parse_args()


def build_file_list(data_dir, per_category, seed, exclude):
    """Échantillonnage équilibré : chaque catégorie reçoit per_category images,
    réparties le plus équitablement possible entre ses classes d'origine."""
    rng = random.Random(seed)
    exclude = set(exclude)
    files, labels, sources = [], [], []
    for cat_idx, cat in enumerate(CATEGORIES):
        classes = [c for c, k in CLASS_MAP.items() if k == cat]
        pools = {}
        for c in classes:
            d = os.path.join(data_dir, c)
            if not os.path.isdir(d):
                print(f"[!] classe absente : {c}")
                continue
            imgs = sorted(f for f in os.listdir(d)
                          if f.lower().endswith((".jpg", ".jpeg", ".png")) and f not in exclude)
            rng.shuffle(imgs)
            pools[c] = [os.path.join(d, f) for f in imgs]
        # répartition "round robin" pour équilibrer les sous-classes
        chosen = []
        idx = 0
        while len(chosen) < per_category and any(pools.values()):
            c = list(pools)[idx % len(pools)]
            if pools[c]:
                chosen.append((pools[c].pop(), c))
            idx += 1
        for path, c in chosen:
            files.append(path)
            labels.append(cat_idx)
            sources.append(c)
        print(f"{cat:13s}: {len(chosen)} images depuis {len(pools)} classes")
    return np.array(files), np.array(labels), np.array(sources)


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
    """Charge les images en mémoire (uint8, 224x224) pour accélérer l'entraînement CPU."""
    out = np.zeros((len(paths), IMG_SIZE, IMG_SIZE, 3), dtype=np.uint8)
    for i, p in enumerate(paths):
        img = tf.io.decode_image(tf.io.read_file(p), channels=3, expand_animations=False)
        out[i] = tf.image.resize(img, (IMG_SIZE, IMG_SIZE)).numpy().astype(np.uint8)
    return out


def make_ds(x, y, batch, training, seed):
    ds = tf.data.Dataset.from_tensor_slices((x, y))
    if training:
        ds = ds.shuffle(len(x), seed=seed)
    return ds.batch(batch).prefetch(tf.data.AUTOTUNE)


def build_model():
    # L'entrée du modèle = pixels RGB bruts [0, 255] (float32).
    # La normalisation MobileNetV2 ([-1, 1]) est faite DANS le modèle,
    # donc l'application Flutter n'a qu'à envoyer les pixels.
    inputs = tf.keras.Input((IMG_SIZE, IMG_SIZE, 3), name="image")
    aug = tf.keras.Sequential([
        tf.keras.layers.RandomFlip("horizontal_and_vertical"),
        tf.keras.layers.RandomRotation(0.15),
        tf.keras.layers.RandomZoom(0.15),
        tf.keras.layers.RandomBrightness(0.2, value_range=(0, 255)),
        tf.keras.layers.RandomContrast(0.2),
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
    return {"accuracy": round(float((pred == y).mean()), 4),
            "confusion_matrix": cm.tolist(), "per_class": per_class}, probs


def main():
    a = parse_args()
    tf.keras.utils.set_random_seed(a.seed)
    os.makedirs(a.out, exist_ok=True)
    t0 = time.time()

    files, labels, sources = build_file_list(a.data, a.per_category, a.seed, a.exclude)
    tr, va, te = stratified_split(labels, a.seed)
    print(f"train={len(tr)} val={len(va)} test={len(te)}")
    print("Chargement des images...")
    X = load_images(files)
    xtr, ytr, xva, yva, xte, yte = X[tr], labels[tr], X[va], labels[va], X[te], labels[te]

    model, base = build_model()
    ds_tr = make_ds(xtr, ytr, a.batch, True, a.seed)
    ds_va = make_ds(xva, yva, a.batch, False, a.seed)

    # Étape 1 : tête seule (base gelée)
    model.compile(optimizer=tf.keras.optimizers.Adam(1e-3),
                  loss="sparse_categorical_crossentropy", metrics=["accuracy"])
    h1 = model.fit(ds_tr, validation_data=ds_va, epochs=a.epochs_head, verbose=2)

    # Étape 2 : fine-tuning des ~30 dernières couches de MobileNetV2
    base.trainable = True
    for layer in base.layers[:-30]:
        layer.trainable = False
    for layer in base.layers:  # garder les BatchNorm gelées
        if isinstance(layer, tf.keras.layers.BatchNormalization):
            layer.trainable = False
    model.compile(optimizer=tf.keras.optimizers.Adam(1e-5),
                  loss="sparse_categorical_crossentropy", metrics=["accuracy"])
    h2 = model.fit(ds_tr, validation_data=ds_va, epochs=a.epochs_ft, verbose=2) if a.epochs_ft else None

    metrics, probs = evaluate(model, xte, yte)
    print(json.dumps(metrics, indent=2))

    # Précision par classe d'origine (utile pour expliquer les limites)
    pred = probs.argmax(1)
    by_source = {}
    for s in sorted(set(sources[te])):
        m = sources[te] == s
        by_source[s] = {"n": int(m.sum()), "accuracy": round(float((pred[m] == yte[m]).mean()), 4)}

    # Export TFLite (sans couches d'augmentation : inactives en inférence)
    converter = tf.lite.TFLiteConverter.from_keras_model(model)
    converter.optimizations = [tf.lite.Optimize.DEFAULT]
    converter.target_spec.supported_types = [tf.float16]
    tflite = converter.convert()
    with open(os.path.join(a.out, "leaf_classifier_mobilenetv2.tflite"), "wb") as f:
        f.write(tflite)
    with open(os.path.join(a.out, "class_labels.txt"), "w") as f:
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
        "model": "MobileNetV2 (ImageNet) + tête dense, fine-tuning 30 dernières couches",
        "dataset": "PlantVillage raw/color (Hughes & Salathé 2015), CC BY-SA 3.0",
        "categories": CATEGORIES,
        "class_map": CLASS_MAP,
        "input": {"shape": [1, IMG_SIZE, IMG_SIZE, 3], "dtype": "float32",
                  "range": "pixels RGB bruts 0-255 (normalisation dans le modèle)"},
        "split": {"train": int(len(tr)), "val": int(len(va)), "test": int(len(te))},
        "history": {"head": {k: [round(v, 4) for v in vals] for k, vals in h1.history.items()},
                    "finetune": ({k: [round(v, 4) for v in vals] for k, vals in h2.history.items()} if h2 else {})},
        "test": metrics,
        "test_by_source_class": by_source,
        "tflite_keras_agreement": f"{agree}/{n_check}",
        "tflite_size_mb": round(len(tflite) / 1e6, 2),
        "train_seconds": int(time.time() - t0),
    }
    with open(os.path.join(a.out, "model_metrics.json"), "w") as f:
        json.dump(report, f, indent=2, ensure_ascii=False)
    print(f"OK - exporté dans {a.out} ({report['tflite_size_mb']} Mo, accord TFLite {agree}/{n_check})")


if __name__ == "__main__":
    main()
