"""Re-teste un modèle TFLite déjà entraîné, SANS ré-entraîner.

Reconstruit exactement les mêmes listes d'images que train_plantdoctor.py
(même graine, mêmes exclusions) :
  - test indépendant : 1 000 images PlantVillage par catégorie, mises de côté
    AVANT l'entraînement (jamais vues) ;
  - test interne : les 15 % de test du découpage entraînement/validation/test ;
  - galerie : les 9 images de l'application.
Puis écrit un metrics.json au format attendu par l'application.

Usage :
  python retester_modele.py --data PlantVillage-Dataset/raw/color \
      --model ../assets/model/plantdoctor_mnv2.tflite --out resultats_retest
"""
import argparse
import json
import os
import sys
import types

import numpy as np
from PIL import Image

# train_plantdoctor importe tensorflow au début : inutile ici (on ne fait que
# reconstruire les listes de fichiers), on le remplace par un module vide.
sys.modules.setdefault("tensorflow", types.ModuleType("tensorflow"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import train_plantdoctor as T  # noqa: E402

GALERIE = [
    "67fb6b30-9542-4606-9438-da3e96b6a2d7___GH_HL Leaf 213.2.JPG",
    "3af2ebf6-bc4d-45e5-a90a-561e8ab3e0bc___CREC_HLB 5713.JPG",
    "7c92fec0-46dd-4130-bf41-b054e974edff___Keller.St_CG 2007.JPG",
    "ce9a3738-55ea-4974-8539-922ed4f864b8___RS_HL 6175.JPG",
    "12a87d9e-367c-491c-a7bf-534dd723678b___UF.GRC_YLCV_Lab 01447.JPG",
    "204c54ed-d895-4fb5-a2ba-4164ea1b19d3___FAM_B.Rot 3163.JPG",
    "c0466e8b-d9cd-4bad-83c0-e8813b17788c___JR_HL 8053.JPG",
    "1a38f06b-da2a-4c57-bef1-a73254896403___RS_Early.B 9178.JPG",
    "8c3d74c6-4523-455e-8be9-06a613d416b4___YLCV_NREC 2264.JPG",
]


def load_interpreter(path):
    try:
        from ai_edge_litert.interpreter import Interpreter
    except ImportError:
        import tensorflow as tf  # vrai tensorflow, si installé
        Interpreter = tf.lite.Interpreter
    it = Interpreter(model_path=path)
    it.allocate_tensors()
    return it


def predict(it, paths):
    inp, out = it.get_input_details()[0], it.get_output_details()[0]
    probs = np.zeros((len(paths), len(T.CATEGORIES)), dtype=np.float32)
    for i, p in enumerate(paths):
        img = Image.open(p).convert("RGB").resize((T.IMG_SIZE, T.IMG_SIZE), Image.BILINEAR)
        x = np.asarray(img, dtype=np.float32)[None]
        it.set_tensor(inp["index"], x)
        it.invoke()
        probs[i] = it.get_tensor(out["index"])[0]
        if (i + 1) % 500 == 0:
            print(f"  {i + 1}/{len(paths)}", flush=True)
    return probs


def metrics_from(probs, y, src):
    pred = probs.argmax(1)
    n = len(T.CATEGORIES)
    cm = np.zeros((n, n), dtype=int)
    for t, p in zip(y, pred):
        cm[t, p] += 1
    per_class = {}
    for i, c in enumerate(T.CATEGORIES):
        tp = cm[i, i]
        prec = tp / max(cm[:, i].sum(), 1)
        rec = tp / max(cm[i, :].sum(), 1)
        f1 = 2 * prec * rec / max(prec + rec, 1e-9)
        per_class[c] = {"precision": round(float(prec), 4), "recall": round(float(rec), 4),
                        "f1": round(float(f1), 4), "support": int(cm[i, :].sum())}
    return {"accuracy": round(float((pred == y).mean()), 4),
            "balanced_accuracy": round(float(np.mean([v["recall"] for v in per_class.values()])), 4),
            "confusion_matrix": cm.tolist(), "per_class": per_class,
            "by_source_class": T.accuracy_by_source(pred, y, src)}


def show(name, m):
    J, Tc = T.CATEGORIES.index("jaunissement"), T.CATEGORIES.index("taches")
    cm = np.array(m["confusion_matrix"])
    print(f"\n=== {name} : {cm.sum()} images ===")
    print(f"accuracy {m['accuracy']:.1%} | équilibrée {m['balanced_accuracy']:.1%}")
    for c, v in m["per_class"].items():
        print(f"  {c:13s} rappel {v['recall']:.1%}  précision {v['precision']:.1%}  (n={v['support']})")
    print(f"  jaunissement prédit « taches » : {cm[J, Tc] / cm[J].sum():.1%} ({cm[J, Tc]} images)")
    print(f"  taches prédites « jaunissement » : {cm[Tc, J] / cm[Tc].sum():.1%} ({cm[Tc, J]} images)")
    print("  matrice (lignes = vrai) :", cm.tolist())
    worst = sorted(m["by_source_class"].items(), key=lambda kv: kv[1]["accuracy"])[:5]
    print("  maladies les plus difficiles :")
    for s, v in worst:
        print(f"    {v['accuracy']:.1%}  {s} (n={v['n']})")


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--data", required=True)
    p.add_argument("--model", required=True)
    p.add_argument("--out", default="resultats_retest")
    p.add_argument("--old-metrics", default=None, help="metrics.json précédent (champs repris)")
    a = p.parse_args()
    os.makedirs(a.out, exist_ok=True)

    # Mêmes réglages que l'entraînement du 18/12 (valeurs par défaut du script)
    (files, labels, sources), (h_files, h_labels, h_sources) = T.build_file_list(
        a.data, 5000, 42, GALERIE, None, set(), holdout=1000)
    is_extra = np.zeros(len(labels), dtype=int)
    tr, va, te = T.stratified_split(labels * 2 + is_extra, 42)
    print(f"train={len(tr)} val={len(va)} test={len(te)} | test indépendant={len(h_files)}")

    it = load_interpreter(a.model)
    print("Test indépendant...")
    hp = predict(it, h_files)
    holdout = metrics_from(hp, h_labels, h_sources)
    T.write_predictions(os.path.join(a.out, "holdout_predictions.csv"), h_files, h_sources, h_labels, hp)
    print("Test interne...")
    tp = predict(it, files[te])
    test = metrics_from(tp, labels[te], sources[te])
    T.write_predictions(os.path.join(a.out, "test_predictions.csv"), files[te], sources[te], labels[te], tp)

    # Galerie de l'application
    gal = []
    for nom in GALERIE:
        for c, cat in T.CLASS_MAP.items():
            f = os.path.join(a.data, c, nom)
            if os.path.exists(f):
                pr = predict(it, [f])[0]
                gal.append({"image": nom, "classe": c, "attendu": cat,
                            "predit": T.CATEGORIES[int(pr.argmax())], "confiance": round(float(pr.max()), 3)})
    ok_gal = sum(g["attendu"] == g["predit"] for g in gal)

    show("TEST INDÉPENDANT (jamais vu)", holdout)
    show("TEST INTERNE", {k: v for k, v in test.items()})
    print(f"\n=== GALERIE : {ok_gal}/{len(gal)} bien classées ===")
    for g in gal:
        print(f"  {'OK ' if g['attendu'] == g['predit'] else 'ERR'} {g['attendu']:13s} -> {g['predit']:13s} {g['confiance']:.0%}  {g['classe']}")

    old = {}
    if a.old_metrics and os.path.exists(a.old_metrics):
        with open(a.old_metrics, encoding="utf-8") as f:
            old = json.load(f)
    test_by_source = test.pop("by_source_class")
    report = {
        "model": "MobileNetV2 (ImageNet) + tête dense, fine-tuning 60 dernières couches",
        "training": {"label_smoothing": 0.1, "early_stopping_patience": 3,
                     "max_epochs_head": 10, "max_epochs_ft": 12,
                     "lr_head": 1e-3, "lr_ft": 2e-5, "reduce_lr_on_plateau": True},
        "dataset": old.get("dataset", "PlantVillage raw/color (Hughes & Salathé 2015), CC BY-SA 3.0"),
        "categories": T.CATEGORIES,
        "class_map": T.CLASS_MAP,
        "input": {"shape": [1, T.IMG_SIZE, T.IMG_SIZE, 3], "dtype": "float32",
                  "range": "pixels RGB bruts 0-255 (normalisation dans le modèle)"},
        "split": {"train": int(len(tr)), "val": int(len(va)), "test": int(len(te))},
        "train_per_category": {c: int((labels[tr] == i).sum()) for i, c in enumerate(T.CATEGORIES)},
        "test": test,
        "test_by_source_class": test_by_source,
        "holdout_test": holdout,
        "gallery": {"ok": ok_gal, "n": len(gal), "images": gal},
        "tflite_size_mb": round(os.path.getsize(a.model) / 1e6, 2),
        "note": "Scores recalculés avec le fichier TFLite final (retester_modele.py), "
                "le metrics.json de l'entraînement ayant été perdu.",
    }
    with open(os.path.join(a.out, "metrics.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=2, ensure_ascii=False)
    print(f"\nmetrics.json écrit dans {a.out}")


if __name__ == "__main__":
    main()
