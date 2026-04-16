param (
    [int]$ConcurrentJobs = 5
)

do {
    $allJobs = Get-Job
    $jobGroups = $allJobs | Group-Object -Property State -AsHashTable
    Write-Progress -Id 1 -Activity "Copying files..." -PercentComplete ([math]::max((($jobGroups.Completed.Count + $jobGroups.Failed.Count) / $allJobs.count) * 100,0)) -Status "Completed: $($jobGroups.Completed.Count), Failed: $($jobGroups.Failed.Count), Running: $($jobGroups.Running.Count), NotStarted: $($jobGroups.NotStarted.Count)"
    Write-Progress -Id 2 -ParentId 1 -Activity "Success" -PercentComplete (($jobGroups.Completed.Count / $allJobs.count) * 100) -Status "$($jobGroups.Completed.Count) of $($allJobs.count) files copied"
    Write-Progress -Id 3 -ParentId 1 -Activity "Failed" -PercentComplete ([math]::max(($jobGroups.Failed.Count / $allJobs.count) * 100,0)) -Status "$($jobGroups.Failed.Count) of $($allJobs.count) files failed"
    Write-Progress -Id 4 -ParentId 1 -Activity "Running" -PercentComplete ([math]::max(($jobGroups.Running.Count / $ConcurrentJobs) * 100,0)) -Status "$($jobGroups.Running.Count) of $($ConcurrentJobs) files running"
}

while ($jobGroups.NotStarted.Count + $jobGroups.Running.Count -gt 0)