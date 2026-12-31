# Saves a picture of every Roblox Studio window every few seconds (test clients are separate windows).
param([int]$Seconds = 150, [double]$Every = 2, [string]$Folder = "shots")
Add-Type -AssemblyName System.Drawing
Add-Type -Namespace W -Name P -MemberDefinition '[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f); [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r); [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h); [DllImport("user32.dll")] public static extern bool SetProcessDPIAware(); public struct RECT { public int L, T, R, B; }'
[void][W.P]::SetProcessDPIAware()
$out = Join-Path $PSScriptRoot $Folder
[void](New-Item -ItemType Directory -Force $out)
$codec = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'
$quality = New-Object Drawing.Imaging.EncoderParameters 1
$quality.Param[0] = New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality), 82L
$end = (Get-Date).AddSeconds($Seconds)
while ((Get-Date) -lt $end) {
  foreach ($p in Get-Process RobloxStudioBeta -ErrorAction SilentlyContinue) {
    $h = $p.MainWindowHandle
    if ($h -eq [IntPtr]::Zero -or [W.P]::IsIconic($h)) { continue }
    $r = New-Object W.P+RECT; [void][W.P]::GetWindowRect($h, [ref]$r)
    $w = $r.R - $r.L; $t = $r.B - $r.T
    if ($w -lt 200 -or $t -lt 200) { continue }
    $b = New-Object Drawing.Bitmap $w, $t; $g = [Drawing.Graphics]::FromImage($b); $dc = $g.GetHdc()
    [void][W.P]::PrintWindow($h, $dc, 2); $g.ReleaseHdc($dc); $g.Dispose()
    $b.Save((Join-Path $out ("{0:HHmmss}_{1}.jpg" -f (Get-Date), $p.Id)), $codec, $quality); $b.Dispose()
  }
  Start-Sleep -Milliseconds ($Every * 1000)
}
"done"
