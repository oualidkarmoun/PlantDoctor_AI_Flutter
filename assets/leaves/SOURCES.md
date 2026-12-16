# Provenance des images de la galerie

Toutes les images proviennent du **PlantVillage Dataset** :

* Hughes, D. P., & Salathé, M. (2015). *An open access repository of images on plant health to enable the development of mobile disease diagnostics.* arXiv:1511.08060.
* Dépôt : https://github.com/spMohanty/PlantVillage-Dataset (dossier `raw/color`)
* Licence : **Creative Commons Attribution-ShareAlike 3.0 (CC BY-SA 3.0)** — utilisation, modification et redistribution autorisées, à condition de **citer la source** et de **partager sous la même licence**. Une copie republiée existe aussi sous licence CC0 sur Mendeley Data (doi:10.17632/tywbtsjrjv.1).

Les images sont utilisées telles quelles (256 × 256 px, non modifiées). Elles ont été **exclues de l'entraînement** du modèle TFLite.

| Fichier | Nom dans l'app | Catégorie (simulation) | Classe PlantVillage d'origine | Fichier d'origine |
|---|---|---|---|---|
| leaf_01_saine.jpg | Image 01 | Feuille saine | `Tomato___healthy` | `67fb6b30-9542-4606-9438-da3e96b6a2d7___GH_HL Leaf 213.2.JPG` |
| leaf_02_jaunissement.jpg | Image 02 | Jaunissement | `Orange___Haunglongbing_(Citrus_greening)` | `3af2ebf6-bc4d-45e5-a90a-561e8ab3e0bc___CREC_HLB 5713.JPG` |
| leaf_03_taches.jpg | Image 03 | Taches visibles | `Tomato___Septoria_leaf_spot` | `7c92fec0-46dd-4130-bf41-b054e974edff___Keller.St_CG 2007.JPG` |
| leaf_04_saine.jpg | Image 04 | Feuille saine | `Apple___healthy` | `ce9a3738-55ea-4974-8539-922ed4f864b8___RS_HL 6175.JPG` |
| leaf_05_jaunissement.jpg | Image 05 | Jaunissement | `Tomato___Tomato_Yellow_Leaf_Curl_Virus` | `12a87d9e-367c-491c-a7bf-534dd723678b___UF.GRC_YLCV_Lab 01447.JPG` |
| leaf_06_taches.jpg | Image 06 | Taches visibles | `Grape___Black_rot` | `204c54ed-d895-4fb5-a2ba-4164ea1b19d3___FAM_B.Rot 3163.JPG` |
| leaf_07_saine.jpg | Image 07 | Feuille saine | `Pepper,_bell___healthy` | `c0466e8b-d9cd-4bad-83c0-e8813b17788c___JR_HL 8053.JPG` |
| leaf_08_taches.jpg | Image 08 | Taches visibles | `Potato___Early_blight` | `1a38f06b-da2a-4c57-bef1-a73254896403___RS_Early.B 9178.JPG` |
| leaf_09_jaunissement.jpg | Image 09 | Jaunissement | `Tomato___Tomato_Yellow_Leaf_Curl_Virus` | `8c3d74c6-4523-455e-8be9-06a613d416b4___YLCV_NREC 2264.JPG` |

La catégorie de simulation est déduite de la classe PlantVillage d'origine (voir le regroupement dans `ml/train_plantdoctor.py`, variable `CLASS_MAP`).
