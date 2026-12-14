param([Parameter(Mandatory=$true)][string]$Source)
$ErrorActionPreference="Stop"
$Source=(Resolve-Path -LiteralPath $Source).Path
$settingsPath=Join-Path $Source 'native/opennow-core/src/settings.rs'
$settingsText=[IO.File]::ReadAllText($settingsPath)
$needle='"gameLanguage":"en_US"'
if ([regex]::Matches($settingsText,[regex]::Escape($needle)).Count -ne 1) { throw 'Unexpected language default' }
$picker=Join-Path $Source 'opennow-qt/qml/state/settings/SettingsState.qml'
$pickerText=[IO.File]::ReadAllText($picker)
$anchor='        const saved = String(settings.gameLanguage || "en_US")'
$spanish='        if (!values.includes("es_ES")) items.unshift({value:"es_ES", label:"Español (España) · es_ES", detail:"Opción local. La disponibilidad depende del juego."})'
if ([regex]::Matches($pickerText,[regex]::Escape($anchor)).Count -ne 1) { throw 'Unexpected language picker' }
$paths=Get-Content -LiteralPath "$PSScriptRoot/base.json" -Raw | ConvertFrom-Json
function Get-BlobId([string]$file) {
    $str=[IO.File]::ReadAllText($file).Replace("`r`n","`n")
    $enc=[Text.Encoding]::UTF8
    $data=$enc.GetBytes("blob "+$enc.GetByteCount($str)+"`0"+$str)
    return [BitConverter]::ToString([Security.Cryptography.SHA1]::Create().ComputeHash($data)).Replace("-","").ToLowerInvariant()
}
foreach ($entry in $paths.PSObject.Properties) {
    $path=Join-Path $Source $entry.Name
    if ((Get-BlobId $path) -ne $entry.Value) { throw "Original incompatible o modificado: $path" }
    if (!(Test-Path -LiteralPath "$PSScriptRoot/overlay/$($entry.Name)")) { throw "Paquete incompleto" }
}
foreach ($entry in $paths.PSObject.Properties) {
    Copy-Item -LiteralPath "$PSScriptRoot/overlay/$($entry.Name)" -Destination (Join-Path $Source $entry.Name)
}
[IO.File]::WriteAllText($picker,$pickerText.Replace($anchor,$spanish+"`n"+$anchor),[Text.UTF8Encoding]::new($false))
[IO.File]::WriteAllText($settingsPath,$settingsText.Replace($needle,'"gameLanguage":"es_ES"'),[Text.UTF8Encoding]::new($false))
Write-Host "MacView aplicado a las fuentes de OpenNOW 1.0.7"
