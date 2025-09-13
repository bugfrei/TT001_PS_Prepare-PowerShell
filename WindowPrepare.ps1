# Win32 API einbinden
# Wird benötigt, da verschieben von Fenstern, größe Ändern und suchen von Fenstern in der PowerShell
# selbst nicht nuterstützt wird. Hierzu ist es notwendig, die Windows API zu verwenden.
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class Win32 {
    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

    [DllImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);

    [DllImport("user32.dll", SetLastError=true, CharSet=CharSet.Auto)]
    public static extern int GetWindowText(IntPtr hWnd, StringBuilder lpString, int nMaxCount);

    [DllImport("user32.dll", SetLastError=true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static extern bool IsWindowVisible(IntPtr hWnd);

    [DllImport("user32.dll", SetLastError=true)]
    public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);

    [DllImport("user32.dll", SetLastError=true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static extern bool MoveWindow(IntPtr hWnd, int X, int Y, int nWidth, int nHeight, bool bRepaint);

    [DllImport("user32.dll", SetLastError=true)]
    public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
}

[StructLayout(LayoutKind.Sequential)]
public struct RECT {
    public int Left;
    public int Top;
    public int Right;
    public int Bottom;
}
"@

# Listet alle sichtbaren Fenster auf
function Get-OpenWindows {
    $global:windows = @()

    $callback = [Win32+EnumWindowsProc] {
        param([IntPtr] $hWnd, [IntPtr] $lParam)

        if ([Win32]::IsWindowVisible($hWnd)) {
            $titleBuilder = New-Object System.Text.StringBuilder 1024
            [void][Win32]::GetWindowText($hWnd, $titleBuilder, $titleBuilder.Capacity)
            $title = $titleBuilder.ToString()
            if ($title -ne "") {
                if ($title.Length -gt 0) {
                    $rect = New-Object RECT
                    [Win32]::GetWindowRect($hWnd, [ref]$rect) | Out-Null

                    $global:windows += [PSCustomObject]@{
                        hWnd   = $hWnd
                        Title  = $title
                        X      = $rect.Left
                        Y      = $rect.Top
                        Width  = $rect.Right - $rect.Left
                        Height = $rect.Bottom - $rect.Top
                    }
                }
            }
        }
        return $true
    }

    [Win32]::EnumWindows($callback, [IntPtr]::Zero) | Out-Null
    return $global:windows
}

# Setzt die Position und Größe eines Fenster
function Set-WindowPosition {
    param(
        $hWnd, # Teil des Fenstertitels
        [int]$X,
        [int]$Y,
        [int]$Width,
        [int]$Height
    )
    $Title = "<unbekannt>"
    if ($hWnd -is [PSCustomObject]) {
        $Title = $hWnd.Title
        $hWnd = $hWnd.hWnd
    }

    if ($hWnd -eq 0) {
        Write-Warning "Fenster '$Title' nicht gefunden."
        return
    }

    # Fenster sichtbar machen (SW_RESTORE = 9)
    [Win32]::ShowWindow($hWnd, 9) | Out-Null

    # Fenster verschieben
    [Win32]::MoveWindow($hWnd, $X, $Y, $Width, $Height, $true) | Out-Null

    Write-Output "Fenster '$Title' verschoben nach ($X,$Y) Größe ${Width}x${Height}"
}

# Vorbereitung der PowerShell Fenster
function Prepare-PowerShell {
    # Gewünschte Anzahl (2), Position und Größe
    $destPos = @(
        @{ X = 0; Y = 0; Width = 727; Height = 678 }, # Linke Seite
        @{ X = 715; Y = 0; Width = 734; Height = 620 } # Rechte Seite
    )
    # 2 Versuche die Fenster zu finden
    # (direkt 2 Fenster vorhanden oder zweites Fenster öffnen und dann nochmal die Fenster suchen)
    $try = 0
    while ($try -le 2) {
        $try++
        $w = Get-OpenWindows
        # PowerShell Fenster suchen
        $ps = $w | Where-Object { $_.Title -like "*PowerShell*" -or $_.Title -like "*Windows PowerShell*" }
        if ($ps -is [PSCustomObject]) { $ps = @($ps) } # In Array umwandeln, wenn nur ein Objekt
        # Oder PowerShell Fenster in denen bereits VIM läuft
        $vim = $w | Where-Object { $_.Title -like "*VIM*" }
        if ($vim -is [PSCustomObject]) { $vim = @($vim) } # In Array umwandeln, wenn nur ein Objekt

        # PowerShell & VIM Fenster in eine Liste
        if ($ps.Count -gt 0 -and $vim.Count -gt 0) {
            $mixed = @()
            $mixed += $ps[0]
            $mixed += $vim[0]
            $ps = $mixed
        }
        # Wenn nicht genug Fenster offen, PowerShell öffnen
        if ($ps.Count -lt $destPos.Count) {
            if ($try -eq 1) {
                ii "C:\Program Files\PowerShell\7\pwsh.exe"
                Start-Sleep -Seconds 2
                continue
            }
            Write-Host "Bitte $($destPos.Count) PowerShell öffnen!"
            return
        }
    }

    write-host "Wird vorbereitet..."
    # Alle Fenster durchlaufen und deren Position und Größe setzen
    for ($i = 0; $i -lt $destPos.Count; $i++) {
        $psWin = $ps[$i]
        $dest = $destPos[$i]
        Set-WindowPosition -hWnd $psWin -X $dest.X -Y $dest.Y -Width $dest.Width -Height $dest.Height
    }
}

# Optionale Funktion, die nur die PowerShell Fenster anzeigt
# Habe ich während der Entwicklung genutzt, ist sonnst nicht wichtig
function Show-PSWin {
    $w = Get-OpenWindows
    $ps = $w | Where-Object { $_.Title -like "*PowerShell*" -or $_.Title -like "*Windows PowerShell*" }
    if ($ps.Count -eq 0) {
        Write-Host "Keine PowerShell Fenster gefunden!"
        return
    }

    write-host "PowerShells:" -ForegroundColor Yellow
    foreach ($win in $ps) {
        Write-Host "PowerShell Fenster gefunden: '$($win.Title)' bei ($($win.X),$($win.Y)) Größe $($win.Width)x$($win.Height)"
    }

    $ps = $w | Where-Object { $_.Title -like "*VIM*" }
    if ($ps.Count -eq 0) {
        Write-Host "Keine VIM Fenster gefunden!"
        return
    }

    write-host "VIM:" -ForegroundColor Yellow
    foreach ($win in $ps) {
        Write-Host "VIM Fenster gefunden: '$($win.Title)' bei ($($win.X),$($win.Y)) Größe $($win.Width)x$($win.Height)"
    }
}

