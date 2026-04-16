[CmdletBinding()]
param (
    [Parameter(Mandatory)]
    [Uri]$SourceUri,

    [Parameter(Mandatory)]
    [Uri]$DestinationUri,

    [int]$ConcurrentJobs = 5,

    [Parameter(Mandatory)]
    [string]$TenantId,

    [Parameter(Mandatory)]
    [string]$ClientId,

    [Parameter(Mandatory)]
    [string]$CertificateThumbprint,

    [switch]$ReturnJobs,

    [switch]$ShowProgress,

    # Site-relative folder to copy FROM (OneDrive commonly uses "Documents"; team sites commonly use "Shared Documents")
    [Parameter()]
    [string]$SourceFolderSiteRelativeUrl = "Documents",

    # Site-relative folder to copy TO (group sites commonly use "Shared Documents")
    [Parameter()]
    [string]$DestinationFolderSiteRelativeUrl = "Shared Documents",

    # If set, deletes source after successful upload (implemented as copy+delete)
    [Parameter()]
    [switch]$Move
)

$connSp = @{
    Tenant     = $TenantId
    ClientId   = $ClientId
    Thumbprint = $CertificateThumbprint
}

$ErrorActionPreference = "Stop"

$sourceConn = Connect-PnPOnline -Url $SourceUri -ReturnConnection @connSp
$destinationConn = Connect-PnPOnline -Url $DestinationUri -ReturnConnection @connSp

$sourceRootFolder = Get-PnPFolder -Url $SourceFolderSiteRelativeUrl -Connection $sourceConn
$destinationRootFolder = Get-PnPFolder -Url $DestinationFolderSiteRelativeUrl -Connection $destinationConn

$sourceRootServerRelativeUrl = $sourceRootFolder.ServerRelativeUrl
$destinationRootServerRelativeUrl = $destinationRootFolder.ServerRelativeUrl

$sourceFiles = Get-PnPFolderItem -Connection $sourceConn -FolderSiteRelativeUrl $SourceFolderSiteRelativeUrl -ItemType File -Recursive

$jobs = foreach ($file in $sourceFiles) {
    Start-ThreadJob -ThrottleLimit $ConcurrentJobs -ScriptBlock {
        param($file, $srcRootUrl, $destRootUrl, $destFolderSiteRelUrl, $move, $SourceUri, $DestinationUri, $connSp)
        $ErrorActionPreference = "Stop"
        $VerbosePreference = 'Continue'
        Import-Module -Name "./Helpers.psm1" -DisableNameChecking

        $relativePath = Get-RelativePathUnderRoot -ItemServerRelativeUrl $file.ServerRelativeUrl -RootFolderServerRelativeUrl $srcRootUrl
        $relativeParent = Split-ParentFolder -RelativePath $relativePath

        $destFolderSiteRelative = if ([string]::IsNullOrEmpty($relativeParent)) {
            $destFolderSiteRelUrl
        }
        else {
            "$destFolderSiteRelUrl/$relativeParent"
        }

        $sourceConnJob = Connect-PnPOnline -Url $SourceUri -ReturnConnection @connSp
        $destConnJob = Connect-PnPOnline -Url $DestinationUri -ReturnConnection @connSp
            
        Ensure-PnPFolderPath -FolderSiteRelativeUrl $destFolderSiteRelative -Connection $destConnJob

        $stream = Get-PnPFile -Url $file.ServerRelativeUrl -AsMemoryStream -Connection $sourceConnJob
        try {
            $stream.Position = 0
            Add-PnPFile -Folder $destFolderSiteRelative -FileName $file.Name -Stream $stream -Connection $destConnJob | Out-Null

            if ($move) {
                Remove-PnPFile -Url $file.ServerRelativeUrl -Force -Connection $sourceConnJob
            }
        }
        finally {
            if ($null -ne $stream) {
                $stream.Dispose()
            }
        }
    } -ArgumentList $file, $sourceRootServerRelativeUrl, $destinationRootServerRelativeUrl, $DestinationFolderSiteRelativeUrl, $Move, $SourceUri, $DestinationUri, $connSp
}

if ($ReturnJobs) {
    $jobs
}

if ($ShowProgress) {
    ./Show-JobProgress.ps1 -ConcurrentJobs $ConcurrentJobs
}