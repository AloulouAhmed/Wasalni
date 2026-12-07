# Livrables : analyse de sécurité MobSF (Wasalni 1.1.0)

| Fichier | Contenu |
|---|---|
| `Wasalni_MobSF_Analyse_Securite.pdf` | Présentation en français, version simplifiée (11 diapositives). L'ancienne version détaillée (14 diapositives) se trouve dans l'historique Git, commit `7e54453` |
| `Guide_Oral_MobSF.md` | Préparation personnelle de l'oral (**à ne pas rendre**) : quoi dire, termes, questions possibles |
| `presentation/slides.html` | Source modifiable de la présentation (HTML/CSS) |
| `Analyse_technique_MobSF.md` | Analyse technique détaillée : méthode, chaque résultat, classement, solutions, limites |
| `mobsf_report/MobSF_Wasalni-1.1.0_report.json` | Rapport MobSF original complet (scan de référence) |
| `mobsf_report/MobSF_Wasalni-1.1.0_report.pdf` | Rapport PDF original produit par MobSF |
| `mobsf_report/MobSF_Wasalni-1.1.0_scorecard.json` | Fiche de score MobSF (74/100) |
| `screenshots/` | Captures de l'interface MobSF v4.7.1 |

L'APK analysé (`dist/Wasalni-1.1.0.apk`, SHA-256
`c2259069ce772de35c355686325c86487281f8ae5c79e5151a26e2df1c5c09a8`) n'est pas dans Git : il est
trop gros et il est partagé à part.

## Régénérer le PDF après modification de `slides.html`

Dans PowerShell (Microsoft Edge est installé avec Windows) :

```
& "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --headless=new --no-pdf-header-footer --print-to-pdf="C:\wasalni\deliverables\Wasalni_MobSF_Analyse_Securite.pdf" "file:///C:/wasalni/deliverables/presentation/slides.html"
```

Chaque `<section class="slide">` donne une page de 1280 × 720 px.

## Refaire le scan MobSF

Prérequis : Docker, sous Linux ou dans WSL 2.

1. `docker run -d --name mobsf -e MOBSF_API_KEY=<clé choisie> -p 8000:8000 opensecurity/mobile-security-framework-mobsf:latest`
2. `curl -F "file=@Wasalni-1.1.0.apk" http://localhost:8000/api/v1/upload -H "Authorization: <clé>"`
   donne le `hash` du scan.
3. `curl -X POST --data "hash=<hash>" http://localhost:8000/api/v1/scan -H "Authorization: <clé>"`
4. Récupérer les rapports avec `/api/v1/report_json`, `/api/v1/download_pdf` et `/api/v1/scorecard`
   (mêmes paramètres).

Sous WSL, garder une session WSL ouverte pendant le scan : sinon la machine virtuelle s'arrête et
le conteneur avec elle.
