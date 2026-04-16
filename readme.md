# Copy files from OneDrive to Group Site

## Problem

Many users using terminated user's OneDrives for collaborative storage. Microsoft policy going into effect to lock down unlicensed but not deleted OneDrive; need to copy files to new Group site.

## Overview

1. Connect to OneDrive and retrieve full list of files
1. For each file start a ThreadJob (Microsoft.PowerShell.ThreadJob module):
    1. `Start-ThreadJob -ThrottleLimit 5`
    1. Connect to each location
    1. In group site, create/verify parent folder exists
    1. Open file as a memory stream (no disk usage)  
    `Get-PnpFile -AsMemoryStream`
    1. Upload the file to the group site from the stream  
    `Add-PnpFile -Stream`

## Gotchas

- Copy-PnpFile didn't work because of the source being OneDrive and the destination group site
  - tenant-my.sharepoint.com vs tenant.sharepoint.com -- PnP module wasn't happy with this
- Latest version only
- MemoryStream is limited to 2GB max file size - wasn't an issue for my use case so far
- Doesn't copy OneNote files
- Rate limits on users vs service principals/applications

## Next Steps

- Later learned about the `/copy` option in Microsoft Graph
  - Server-side copy, faster but with different limits around item size and number of items
- Move to Azure Function with an http trigger to take the source and destination instead of running locally
