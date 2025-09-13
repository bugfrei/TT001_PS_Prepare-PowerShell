# Skript zum automatischen anordnen Fenster

Der Befehl `Prepare-PowerShell` ordnet automatisch 2 Fenster der PowerShell
(oder Fenster mit PowerShell im Titel) so an, das sie perfekt zur OBS Szene passen.

# Enthält folgende Funktionen:

`Get-OpenWindows`
    Listet alle offenen/sichtbaren Fenster auf
`Set-WindowPosition`
    Setzt die Fensterposition. Als `hWnd` Parameter kann die Fenster-Adresse oder auch ein zurückgegebenes Objekt von `Get-OpenWindows` übergeben werden.
    `X`, `Y`, `Width` und `Height` sind die Position und Größe
`Prepare-PowerShell`
    Ordnet die Fenster entsprechend. Notfalls wird automatisch ein zweites PowerShell Fenster geöffnet.
    Alternativ kann in einem PowerShell Fenster bereits VIM laufen.

`Show-PSWin`
    Listet alle PowerShell Fenster auf. Habe ich während der Entwicklung des Skriptes genutzt und hat keinen besonderen nutzen.

