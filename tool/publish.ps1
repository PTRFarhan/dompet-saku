# Dompet Saku: publish sekali klik
# 1. Memasang Git dan GitHub CLI jika belum ada
# 2. Login GitHub lewat browser (bisa pilih akun)
# 3. Membuat repo, mengisi GitHub Secrets, mengaktifkan GitHub Pages
# 4. Mengunggah kode, lalu menunggu build APK dan website selesai

$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

function Info($m) { Write-Host ""; Write-Host "== $m" -ForegroundColor Cyan }
function Ok($m) { Write-Host $m -ForegroundColor Green }
function Fail($m) {
    Write-Host ""
    Write-Host "GAGAL: $m" -ForegroundColor Red
    exit 1
}
function RefreshPath {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                [Environment]::GetEnvironmentVariable('Path', 'User') +
                ';C:\Program Files\Git\cmd;C:\Program Files\GitHub CLI'
}
function Ensure($cmd, $id, $nama) {
    if (Get-Command $cmd -ErrorAction SilentlyContinue) { return }
    Info "Memasang $nama"
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Fail "$nama belum terpasang dan winget tidak tersedia. Pasang $nama secara manual lalu jalankan PUBLISH.bat lagi."
    }
    winget install --id $id -e --source winget --accept-source-agreements --accept-package-agreements
    RefreshPath
    if (-not (Get-Command $cmd -ErrorAction SilentlyContinue)) {
        Fail "$nama sudah dipasang tetapi belum terbaca. Tutup jendela ini lalu jalankan PUBLISH.bat sekali lagi."
    }
}

Write-Host "==============================================" -ForegroundColor Yellow
Write-Host "  Dompet Saku - publish APK dan website" -ForegroundColor Yellow
Write-Host "==============================================" -ForegroundColor Yellow

RefreshPath
Ensure 'git' 'Git.Git' 'Git'
Ensure 'gh' 'GitHub.cli' 'GitHub CLI'

# ---------- File rahasia ----------
$rd = Join-Path $root '_rahasia'
foreach ($f in 'keystore.b64', 'google-services.json', 'secrets.txt') {
    if (-not (Test-Path (Join-Path $rd $f))) { Fail "File _rahasia\$f tidak ditemukan." }
}
$sec = @{}
Get-Content (Join-Path $rd 'secrets.txt') | ForEach-Object {
    if ($_ -match '^\s*([A-Z_]+)\s*=\s*(\S+)\s*$') { $sec[$Matches[1]] = $Matches[2] }
}
foreach ($k in 'KEYSTORE_PASSWORD', 'FIREBASE_WEB_API_KEY') {
    if (-not $sec[$k]) { Fail "$k tidak ada di _rahasia\secrets.txt" }
}

# ---------- Login GitHub ----------
Info 'Login GitHub'
$user = $null
$cek = gh api user --jq .login 2>$null
if ($LASTEXITCODE -eq 0 -and $cek) {
    $j = Read-Host "Sudah login sebagai '$cek'. Pakai akun ini? Ketik Y untuk ya, N untuk pilih akun lain"
    if ($j -notmatch '^[nN]') { $user = "$cek".Trim() }
}
if (-not $user) {
    Write-Host 'Sebentar lagi muncul kode 8 karakter dan browser akan terbuka.'
    Write-Host 'Di browser: login dengan akun GitHub yang ingin dipakai, masukkan kode itu, lalu Authorize.'
    Write-Host 'Kalau browser sudah login akun lain, klik foto profil di github.com > Sign out dulu.'
    Write-Host 'Jika ditanya "Authenticate Git with your GitHub credentials?", tekan Enter.'
    Write-Host ''
    gh auth login --hostname github.com --git-protocol https --web --scopes 'repo,workflow'
    if ($LASTEXITCODE -ne 0) { Fail 'Login GitHub gagal atau dibatalkan.' }
    $user = "$(gh api user --jq .login)".Trim()
}
if (-not $user) { Fail 'Tidak bisa membaca akun GitHub.' }
gh auth setup-git 2>$null | Out-Null
$uid = "$(gh api user --jq .id)".Trim()
Ok "Akun GitHub: $user"

$repo = Read-Host 'Nama repo (tekan Enter untuk dompet-saku)'
if (-not $repo) { $repo = 'dompet-saku' }
$full = "$user/$repo"
$domain = "$($user.ToLower()).github.io"
$site = "https://$domain/$repo/"

# ---------- Repo ----------
Info "Menyiapkan repo $full"
gh repo view $full *> $null
if ($LASTEXITCODE -ne 0) {
    gh repo create $full --public --description 'Dompet Saku: pencatat uang masuk dan keluar'
    if ($LASTEXITCODE -ne 0) { Fail 'Gagal membuat repo.' }
    Ok 'Repo dibuat.'
} else {
    Ok 'Repo sudah ada, isinya akan diperbarui.'
}

# ---------- Secrets ----------
Info 'Mengisi GitHub Secrets'
gh secret set KEYSTORE_PASSWORD -R $full --body $sec['KEYSTORE_PASSWORD']
if ($LASTEXITCODE -ne 0) { Fail 'Gagal mengisi KEYSTORE_PASSWORD' }
gh secret set FIREBASE_WEB_API_KEY -R $full --body $sec['FIREBASE_WEB_API_KEY']
if ($LASTEXITCODE -ne 0) { Fail 'Gagal mengisi FIREBASE_WEB_API_KEY' }
Get-Content -Raw (Join-Path $rd 'keystore.b64') | gh secret set KEYSTORE_BASE64 -R $full
if ($LASTEXITCODE -ne 0) { Fail 'Gagal mengisi KEYSTORE_BASE64' }
Get-Content -Raw (Join-Path $rd 'google-services.json') | gh secret set GOOGLE_SERVICES_JSON -R $full
if ($LASTEXITCODE -ne 0) { Fail 'Gagal mengisi GOOGLE_SERVICES_JSON' }
Ok '4 secret terisi.'

# ---------- Kode ----------
Info 'Mengunggah kode'
if (-not (Test-Path (Join-Path $root '.git'))) {
    git init -q
    git checkout -q -b main 2>$null
}
git config user.name $user
git config user.email "$uid+$user@users.noreply.github.com"
git add -A
$bocor = git ls-files -- '_rahasia' '*.jks' 'android/key.properties' 'android/app/google-services.json'
if ($bocor) { Fail "File rahasia ikut masuk git: $bocor. Periksa .gitignore." }
git commit -q -m 'Update Dompet Saku' 2>$null | Out-Null
git branch -M main
git remote remove origin 2>$null
git remote add origin "https://github.com/$full.git"
git push -u origin main
if ($LASTEXITCODE -ne 0) {
    $j = Read-Host 'Push ditolak karena isi repo di GitHub berbeda. Timpa dengan isi folder ini? (y/N)'
    if ($j -match '^[yY]') {
        git push -u origin main --force
        if ($LASTEXITCODE -ne 0) { Fail 'Push gagal.' }
    } else {
        Fail 'Dibatalkan.'
    }
}
Ok 'Kode terunggah.'

# ---------- GitHub Pages ----------
Info 'Mengaktifkan GitHub Pages'
gh api -X POST "repos/$full/pages" -f build_type=workflow *> $null
if ($LASTEXITCODE -ne 0) { gh api -X PUT "repos/$full/pages" -f build_type=workflow *> $null }
Ok "Pages aktif (sumber: GitHub Actions)."

# ---------- Tunggu build ----------
Info 'Menunggu build APK dan website (sekitar 8 sampai 15 menit)'
$run = $null
for ($i = 0; $i -lt 12 -and -not $run; $i++) {
    Start-Sleep -Seconds 5
    $run = "$(gh run list -R $full --workflow build.yml -L 1 --json databaseId --jq '.[0].databaseId' 2>$null)".Trim()
}
if (-not $run) {
    gh workflow run build.yml -R $full
    Start-Sleep -Seconds 8
    $run = "$(gh run list -R $full --workflow build.yml -L 1 --json databaseId --jq '.[0].databaseId')".Trim()
}
Start-Process "https://github.com/$full/actions"
gh run watch $run -R $full --exit-status --interval 15
$hasil = $LASTEXITCODE

Write-Host ''
if ($hasil -eq 0) {
    Write-Host '==============================================' -ForegroundColor Green
    Write-Host ' SELESAI' -ForegroundColor Green
    Write-Host '==============================================' -ForegroundColor Green
    Write-Host "Website : $site"
    Write-Host "APK     : $($site)dompet-saku.apk"
    Write-Host "Rilis   : https://github.com/$full/releases/latest"
    Write-Host ''
    Write-Host 'Website kadang butuh 1 sampai 2 menit lagi sebelum bisa dibuka.'
    Start-Process $site
} else {
    $log = Join-Path $root 'build-error.txt'
    gh run view $run -R $full --log-failed 2>$null | Select-Object -Last 120 | Out-File -Encoding utf8 $log
    Write-Host 'Build gagal.' -ForegroundColor Red
    Write-Host "Isi error disimpan di build-error.txt. Kirim file itu ke Claude untuk diperbaiki."
    Start-Process notepad.exe $log
}

Write-Host ''
Write-Host "PENTING: pastikan '$domain' ada di Firebase > Authentication > Settings > Authorized domains," -ForegroundColor Yellow
Write-Host 'supaya login Google di website bisa jalan.' -ForegroundColor Yellow
