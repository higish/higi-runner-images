################################################################################
##  File:  Install-Kotlin.ps1
##  Desc:  Install Kotlin
##  Supply chain security: Kotlin - checksum validation
################################################################################

# Install Kotlin
$kotlinVersion = (Get-ToolsetContent).kotlin.version

$releases = Get-GithubReleasesByVersion -Repository "JetBrains/kotlin" -Version $kotlinVersion -WithAssetsOnly
$kotlinDownloadUrl = foreach ($release in $releases) {
    $assetName = "kotlin-compiler-$($release.version).zip"
    $asset = $release.assets | Where-Object name -CEQ $assetName
    if ($asset) {
        $asset.browser_download_url
        break
    }
}
if (-not $kotlinDownloadUrl) {
    throw "No standard Kotlin compiler ZIP found for version $kotlinVersion"
}
$kotlinArchivePath = Invoke-DownloadWithRetry $kotlinDownloadUrl

#region Supply chain security
$externalHash = Get-Content $(Invoke-DownloadWithRetry "$kotlinDownloadUrl.sha256")
Test-FileChecksum $kotlinArchivePath -ExpectedSHA256Sum $externalHash
#endregion

Write-Host "Expand Kotlin archive"
$kotlinPath = "C:\tools"
Expand-7ZipArchive -Path $kotlinArchivePath -DestinationPath $kotlinPath

# Add to PATH
Add-MachinePathItem "$kotlinPath\kotlinc\bin"

Invoke-PesterTests -TestFile "Tools" -TestName "Kotlin"
