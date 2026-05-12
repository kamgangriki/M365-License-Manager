# ============================================
# Invoke-LicenseOptimizer.ps1
# Analyse et optimisation des licences M365
# Auteur : Riki Kamgang
# ============================================

param(
    [string]$CsvPath = "..\data\licenses.csv",
    [string]$OutputHtml = "..\reports\license-report.html",
    [string]$LogPath = "..\logs\license-optimizer.log",
    [int]$JoursInactivite = 90
)

function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logLine = "[$timestamp] [$Level] $Message"
    Add-Content -Path $LogPath -Value $logLine
    switch ($Level) {
        "INFO"    { Write-Host $logLine -ForegroundColor Cyan }
        "SUCCESS" { Write-Host $logLine -ForegroundColor Green }
        "WARNING" { Write-Host $logLine -ForegroundColor Yellow }
        "ERROR"   { Write-Host $logLine -ForegroundColor Red }
    }
}

Write-Host "=== M365 License Optimizer ===" -ForegroundColor Cyan
Write-Host "Analyse des licences en cours..." -ForegroundColor Yellow

New-Item -ItemType Directory -Path (Split-Path $LogPath) -Force | Out-Null
New-Item -ItemType Directory -Path (Split-Path $OutputHtml) -Force | Out-Null

$users = Import-Csv -Path $CsvPath -Delimiter ","
$dateRef = (Get-Date).AddDays(-$JoursInactivite)

Write-Log "$($users.Count) utilisateur(s) analysé(s)" "INFO"

# ── ANALYSE ──
$results = @()
foreach ($user in $users) {
    $dernierLogin = [datetime]$user.DerniereConnexion
    $joursInactif = ((Get-Date) - $dernierLogin).Days
    $cout = [int]$user.CoutMensuel

    $recommandation = ""
    $priorite = ""
    $economie = 0

    if ($user.StatutCompte -eq "Inactif") {
        $recommandation = "Supprimer la licence — compte inactif"
        $priorite = "Critique"
        $economie = $cout
        Write-Log "⚠️ Compte inactif détecté : $($user.Utilisateur) ($cout€/mois)" "WARNING"
    } elseif ($joursInactif -gt $JoursInactivite) {
        $recommandation = "Vérifier l'utilisation — inactif depuis $joursInactif jours"
        $priorite = "Haute"
        $economie = $cout
        Write-Log "⚠️ Utilisateur inactif : $($user.Utilisateur) ($joursInactif jours)" "WARNING"
    } elseif ($user.Licence -eq "Microsoft365-E5" -and $user.Departement -notin @("IT","Direction")) {
        $recommandation = "Rétrograder vers E3 — licence E5 non justifiée"
        $priorite = "Moyenne"
        $economie = 35 - 22
        Write-Log "💡 Licence surdimensionnée : $($user.Utilisateur) (E5 → E3)" "INFO"
    } elseif ($user.Licence -eq "Microsoft365-E3" -and $user.Departement -eq "RH") {
        $recommandation = "Rétrograder vers E1 — E3 non nécessaire pour les RH"
        $priorite = "Faible"
        $economie = 22 - 8
        Write-Log "💡 Optimisation possible : $($user.Utilisateur) (E3 → E1)" "INFO"
    } else {
        $recommandation = "Licence optimale — aucune action requise"
        $priorite = "Aucune"
        $economie = 0
    }

    $results += [PSCustomObject]@{
        Utilisateur     = $user.Utilisateur
        Email           = $user.Email
        Departement     = $user.Departement
        Licence         = $user.Licence
        DerniereConnexion = $user.DerniereConnexion
        JoursInactif    = $joursInactif
        StatutCompte    = $user.StatutCompte
        CoutMensuel     = $cout
        Recommandation  = $recommandation
        Priorite        = $priorite
        EconomieMensuelle = $economie
    }
}

# ── STATISTIQUES ──
$totalCout = ($results | Measure-Object -Property CoutMensuel -Sum).Sum
$totalEconomie = ($results | Measure-Object -Property EconomieMensuelle -Sum).Sum
$coutOptimise = $totalCout - $totalEconomie
$nbCritique = ($results | Where-Object { $_.Priorite -eq "Critique" }).Count
$nbHaute = ($results | Where-Object { $_.Priorite -eq "Haute" }).Count
$nbMoyenne = ($results | Where-Object { $_.Priorite -eq "Moyenne" }).Count
$nbOptimal = ($results | Where-Object { $_.Priorite -eq "Aucune" }).Count

Write-Log "Analyse terminée — Économies potentielles : $totalEconomie€/mois" "SUCCESS"

# ── GÉNÉRATION HTML ──
$dateGeneration = Get-Date -Format "dd/MM/yyyy à HH:mm"

$rows = ""
foreach ($r in $results) {
    $prioriteBadge = switch ($r.Priorite) {
        "Critique" { "<span class='badge red'>🔴 Critique</span>" }
        "Haute"    { "<span class='badge orange'>🟠 Haute</span>" }
        "Moyenne"  { "<span class='badge blue'>🔵 Moyenne</span>" }
        "Faible"   { "<span class='badge gray'>⚪ Faible</span>" }
        "Aucune"   { "<span class='badge green'>✅ Optimal</span>" }
    }
    $statutBadge = if ($r.StatutCompte -eq "Actif") {
        "<span class='badge green'>✅ Actif</span>"
    } else {
        "<span class='badge red'>❌ Inactif</span>"
    }
    $economieTxt = if ($r.EconomieMensuelle -gt 0) {
        "<span class='badge orange'>-$($r.EconomieMensuelle)€/mois</span>"
    } else {
        "<span class='badge green'>0€</span>"
    }
    $rowClass = switch ($r.Priorite) {
        "Critique" { "style='background:#ffebee'" }
        "Haute"    { "style='background:#fff3e0'" }
        "Moyenne"  { "style='background:#e3f2fd'" }
        default    { "" }
    }

    $rows += "<tr $rowClass>
        <td><strong>$($r.Utilisateur)</strong></td>
        <td>$($r.Email)</td>
        <td>$($r.Departement)</td>
        <td><code>$($r.Licence)</code></td>
        <td>$statutBadge</td>
        <td>$($r.JoursInactif) jours</td>
        <td><strong>$($r.CoutMensuel)€</strong></td>
        <td>$economieTxt</td>
        <td>$prioriteBadge</td>
        <td>$($r.Recommandation)</td>
    </tr>"
}

$html = @"
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <title>M365 License Optimizer</title>
    <style>
        * { box-sizing: border-box; margin: 0; padding: 0; }
        body { font-family: Segoe UI, sans-serif; background: #f0f2f5; }
        .header { background: linear-gradient(135deg, #1a237e, #0d47a1); color: white; padding: 25px 40px; }
        .header h1 { font-size: 26px; margin-bottom: 8px; }
        .header p { opacity: 0.8; font-size: 13px; }
        .container { max-width: 1300px; margin: 30px auto; padding: 0 20px; }
        .stats { display: flex; gap: 15px; margin-bottom: 25px; flex-wrap: wrap; }
        .stat { background: white; border-radius: 10px; padding: 20px 25px; box-shadow: 0 2px 10px rgba(0,0,0,0.08); flex: 1; min-width: 140px; border-top: 4px solid #0d47a1; }
        .stat h2 { font-size: 28px; color: #0d47a1; margin-bottom: 5px; }
        .stat p { font-size: 13px; color: #666; }
        .stat.green { border-top-color: #388e3c; } .stat.green h2 { color: #388e3c; }
        .stat.red { border-top-color: #d32f2f; } .stat.red h2 { color: #d32f2f; }
        .stat.orange { border-top-color: #f57c00; } .stat.orange h2 { color: #f57c00; }
        .stat.purple { border-top-color: #7b1fa2; } .stat.purple h2 { color: #7b1fa2; }
        .saving-banner { background: linear-gradient(135deg, #388e3c, #2e7d32); color: white; border-radius: 10px; padding: 20px 30px; margin-bottom: 25px; display: flex; justify-content: space-between; align-items: center; }
        .saving-banner h2 { font-size: 22px; }
        .saving-banner p { opacity: 0.9; font-size: 14px; margin-top: 5px; }
        .saving-amount { font-size: 42px; font-weight: bold; }
        .section { background: white; border-radius: 10px; padding: 25px; box-shadow: 0 2px 10px rgba(0,0,0,0.08); margin-bottom: 25px; overflow-x: auto; }
        .section h2 { font-size: 16px; color: #0d47a1; margin-bottom: 15px; padding-bottom: 10px; border-bottom: 2px solid #e3f2fd; text-transform: uppercase; }
        table { width: 100%; border-collapse: collapse; min-width: 900px; }
        th { background: #0d47a1; color: white; padding: 10px 14px; text-align: left; font-size: 12px; }
        td { padding: 10px 14px; border-bottom: 1px solid #f0f0f0; font-size: 12px; }
        tr:hover { filter: brightness(0.97); }
        .badge { padding: 3px 8px; border-radius: 20px; font-size: 11px; font-weight: bold; color: white; display: inline-block; }
        .badge.green { background: #388e3c; }
        .badge.red { background: #d32f2f; }
        .badge.orange { background: #f57c00; }
        .badge.blue { background: #1565c0; }
        .badge.gray { background: #757575; }
        code { background: #f5f5f5; padding: 2px 6px; border-radius: 4px; font-size: 11px; color: #1565c0; }
        .footer { text-align: center; color: #999; font-size: 12px; padding: 20px; }
    </style>
</head>
<body>
    <div class="header">
        <h1>💰 M365 License Optimizer</h1>
        <p>Généré le $dateGeneration | Seuil inactivité : $JoursInactivite jours | Administrateur : Riki Kamgang</p>
    </div>
    <div class="container">
        <div class="saving-banner">
            <div>
                <h2>💡 Économies potentielles identifiées</h2>
                <p>En appliquant toutes les recommandations ci-dessous</p>
            </div>
            <div style="text-align:right">
                <div class="saving-amount">$totalEconomie€<span style="font-size:18px">/mois</span></div>
                <div style="font-size:14px; opacity:0.9">soit $([math]::Round($totalEconomie * 12))€/an</div>
            </div>
        </div>

        <div class="stats">
            <div class="stat"><h2>$($results.Count)</h2><p>Utilisateurs analysés</p></div>
            <div class="stat red"><h2>$totalCout€</h2><p>Coût mensuel actuel</p></div>
            <div class="stat green"><h2>$coutOptimise€</h2><p>Coût après optimisation</p></div>
            <div class="stat red"><h2>$nbCritique</h2><p>Actions critiques</p></div>
            <div class="stat orange"><h2>$nbHaute</h2><p>Priorité haute</p></div>
            <div class="stat green"><h2>$nbOptimal</h2><p>Licences optimales</p></div>
        </div>

        <div class="section">
            <h2>📊 Analyse détaillée des licences</h2>
            <table>
                <tr>
                    <th>Utilisateur</th>
                    <th>Email</th>
                    <th>Département</th>
                    <th>Licence</th>
                    <th>Statut</th>
                    <th>Inactivité</th>
                    <th>Coût/mois</th>
                    <th>Économie</th>
                    <th>Priorité</th>
                    <th>Recommandation</th>
                </tr>
                $rows
            </table>
        </div>

        <p class="footer">M365-License-Manager — Riki Kamgang | github.com/kamgangriki | linkedin.com/in/rikikamgang</p>
    </div>
</body>
</html>
"@

$html | Out-File -FilePath $OutputHtml -Encoding UTF8
Write-Log "Rapport HTML généré : $OutputHtml" "SUCCESS"
Start-Process $OutputHtml

Write-Host "`n=== Analyse terminée ! ===" -ForegroundColor Cyan
Write-Host "💰 Coût actuel      : $totalCout€/mois" -ForegroundColor Yellow
Write-Host "✅ Coût optimisé    : $coutOptimise€/mois" -ForegroundColor Green
Write-Host "💡 Économies        : $totalEconomie€/mois ($([math]::Round($totalEconomie * 12))€/an)" -ForegroundColor Green
Write-Host "🔴 Actions critiques : $nbCritique" -ForegroundColor Red
