function Ensure-PnPFolderPath {
    [cmdletbinding()]
    param (
        [Parameter(Mandatory)]
        [string]$FolderSiteRelativeUrl,
        [Parameter(Mandatory)]
        $Connection
    )

    $segments = $FolderSiteRelativeUrl -split '/'
    if ($segments.Count -le 1) {
        return
    }

    $current = $segments[0]
    for ($i = 1; $i -lt $segments.Count; $i++) {
        $name = $segments[$i]
        if ([string]::IsNullOrWhiteSpace($name)) {
            continue
        }
        try {
            Add-PnPFolder -Name $name -Folder $current -Connection $Connection | Out-Null
        }
        catch {
            # Folder already exists or cannot be created; ignore only "already exists"-type failures.
            # PnP doesn't expose a stable error code here, so we keep it simple and only suppress
            # errors that clearly indicate existence.
            if ($_.Exception.Message -notmatch 'already exists|exists') {
                throw
            }
        }
        $current = "$current/$name"
    }
}

function Get-RelativePathUnderRoot {
    [cmdletbinding()]
    param (
        [Parameter(Mandatory)]
        [string]$ItemServerRelativeUrl,
        [Parameter(Mandatory)]
        [string]$RootFolderServerRelativeUrl
    )

    if (-not $ItemServerRelativeUrl.StartsWith($RootFolderServerRelativeUrl, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Item URL '$ItemServerRelativeUrl' is not under root '$RootFolderServerRelativeUrl'."
    }
    return $ItemServerRelativeUrl.Substring($RootFolderServerRelativeUrl.Length).TrimStart('/')
}

function Split-ParentFolder {
    [cmdletbinding()]
    param (
        [Parameter(Mandatory)]
        [string]$RelativePath
    )

    $lastSlash = $RelativePath.LastIndexOf('/')
    if ($lastSlash -lt 0) {
        return ""
    }
    return $RelativePath.Substring(0, $lastSlash)
}