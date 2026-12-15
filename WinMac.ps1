Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) {
    throw "WinMac doit etre lance sur Windows 10 ou Windows 11."
}

$script:BackupPath = Join-Path $env:LOCALAPPDATA "WinMac\backup.json"
$script:IsWindows11 = [Environment]::OSVersion.Version.Build -ge 22000
$script:PersonalizePath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
$script:TaskbarPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
$script:DesktopPath = "HKCU:\Control Panel\Desktop"

function Get-RegistrySnapshot {
    param([string]$Path, [string]$Name)

    $subKeyPath = $Path -replace "^HKCU:\\", ""
    $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($subKeyPath)
    if ($null -eq $key) {
        return [pscustomobject]@{
            Path = $Path; Name = $Name; Exists = $false; Value = $null; Kind = $null
        }
    }

    try {
        if ($key.GetValueNames() -notcontains $Name) {
            return [pscustomobject]@{
                Path = $Path; Name = $Name; Exists = $false; Value = $null; Kind = $null
            }
        }

        return [pscustomobject]@{
            Path = $Path
            Name = $Name
            Exists = $true
            Value = $key.GetValue($Name, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
            Kind = $key.GetValueKind($Name).ToString()
        }
    }
    finally {
        $key.Dispose()
    }
}

function Save-Backup {
    if (Test-Path $script:BackupPath) {
        return
    }

    $parent = Split-Path $script:BackupPath -Parent
    New-Item -ItemType Directory -Path $parent -Force | Out-Null

    $values = @(
        (Get-RegistrySnapshot $script:PersonalizePath "AppsUseLightTheme")
        (Get-RegistrySnapshot $script:PersonalizePath "SystemUsesLightTheme")
        (Get-RegistrySnapshot $script:TaskbarPath "TaskbarAl")
        (Get-RegistrySnapshot $script:DesktopPath "Wallpaper")
    )
    $values | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $script:BackupPath -Encoding UTF8
}

function Set-RegistryDword {
    param([string]$Path, [string]$Name, [int]$Value)

    $subKeyPath = $Path -replace "^HKCU:\\", ""
    $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($subKeyPath)
    try {
        $key.SetValue($Name, $Value, [Microsoft.Win32.RegistryValueKind]::DWord)
    }
    finally {
        $key.Dispose()
    }
}

function Set-DesktopWallpaper {
    param([string]$Path)

    if (-not ("WinMac.NativeMethods" -as [type])) {
        Add-Type -Namespace WinMac -Name NativeMethods -MemberDefinition @"
[System.Runtime.InteropServices.DllImport("user32.dll", SetLastError = true, CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
public static extern bool SystemParametersInfo(int action, int param, string value, int update);
"@
    }

    if (-not [WinMac.NativeMethods]::SystemParametersInfo(20, 0, $Path, 3)) {
        $code = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
        throw "Windows n'a pas pu appliquer le fond d'ecran (erreur $code)."
    }
}

function Restore-Backup {
    if (-not (Test-Path $script:BackupPath)) {
        throw "Aucune sauvegarde WinMac n'a ete trouvee."
    }

    $entries = @(Get-Content -LiteralPath $script:BackupPath -Raw | ConvertFrom-Json)
    foreach ($entry in $entries) {
        $subKeyPath = $entry.Path -replace "^HKCU:\\", ""
        $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($subKeyPath)
        try {
            if ($entry.Exists) {
                $kind = [Microsoft.Win32.RegistryValueKind]$entry.Kind
                $key.SetValue($entry.Name, $entry.Value, $kind)
            }
            else {
                $key.DeleteValue($entry.Name, $false)
            }
        }
        finally {
            $key.Dispose()
        }
    }

    $wallpaper = $entries | Where-Object { $_.Path -eq $script:DesktopPath -and $_.Name -eq "Wallpaper" }
    if ($wallpaper.Exists -and $wallpaper.Value) {
        Set-DesktopWallpaper $wallpaper.Value
    }

    Remove-Item -LiteralPath $script:BackupPath -Force
}

function Open-Dock {
    if ($script:DockForm -and -not $script:DockForm.IsDisposed) {
        $script:DockForm.Activate()
        return
    }

    $script:DockForm = New-Object System.Windows.Forms.Form
    $script:DockForm.Text = "WinMac Dock"
    $script:DockForm.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
    $script:DockForm.ShowInTaskbar = $false
    $script:DockForm.TopMost = $true
    $script:DockForm.StartPosition = "Manual"
    $script:DockForm.BackColor = [System.Drawing.Color]::FromArgb(35, 38, 45)
    $script:DockForm.Opacity = 0.96
    $script:DockForm.ClientSize = New-Object System.Drawing.Size(390, 82)

    $area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    $script:DockForm.Left = $area.Left + [int](($area.Width - $script:DockForm.Width) / 2)
    $script:DockForm.Top = $area.Bottom - $script:DockForm.Height - 12

    $items = @(
        @{ Text = "[ ]`nFiles"; Target = "explorer.exe" }
        @{ Text = "@`nWeb"; Target = "https://www.bing.com" }
        @{ Text = "*`nSettings"; Target = "ms-settings:" }
        @{ Text = ">_`nTerminal"; Target = "powershell.exe" }
    )
    $x = 12
    foreach ($item in $items) {
        $button = New-Object System.Windows.Forms.Button
        $button.Text = $item.Text
        $button.Tag = $item.Target
        $button.SetBounds($x, 8, 80, 64)
        $button.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
        $button.FlatAppearance.BorderSize = 0
        $button.BackColor = $script:DockForm.BackColor
        $button.ForeColor = [System.Drawing.Color]::White
        $button.Font = New-Object System.Drawing.Font("Segoe UI", 11)
        $button.Add_Click({
            param($sender, $eventArgs)
            try {
                Start-Process -FilePath $sender.Tag
            }
            catch {
                [System.Windows.Forms.MessageBox]::Show(
                    "Impossible d'ouvrir $($sender.Tag).`n$($_.Exception.Message)",
                    "WinMac",
                    [System.Windows.Forms.MessageBoxButtons]::OK,
                    [System.Windows.Forms.MessageBoxIcon]::Error
                ) | Out-Null
            }
        })
        $script:DockForm.Controls.Add($button)
        $x += 84
    }

    $closeDock = New-Object System.Windows.Forms.Button
    $closeDock.Text = "x"
    $closeDock.SetBounds(366, 3, 20, 20)
    $closeDock.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
    $closeDock.FlatAppearance.BorderSize = 0
    $closeDock.BackColor = $script:DockForm.BackColor
    $closeDock.ForeColor = [System.Drawing.Color]::White
    $closeDock.Add_Click({ $script:DockForm.Close() })
    $script:DockForm.Controls.Add($closeDock)

    $script:DockForm.Show()
}

$form = New-Object System.Windows.Forms.Form
$form.Text = "WinMac"
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
$form.MaximizeBox = $false
$form.MinimizeBox = $true
$form.ClientSize = New-Object System.Drawing.Size(520, 360)
$form.BackColor = [System.Drawing.Color]::FromArgb(245, 246, 249)
$form.Font = New-Object System.Drawing.Font("Segoe UI", 10)

$title = New-Object System.Windows.Forms.Label
$title.Text = "WinMac"
$title.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 22)
$title.SetBounds(24, 18, 460, 42)
$form.Controls.Add($title)

$subtitle = New-Object System.Windows.Forms.Label
$subtitle.Text = "Un style inspire de macOS, avec restauration des reglages."
$subtitle.SetBounds(27, 62, 465, 28)
$form.Controls.Add($subtitle)

$themeLabel = New-Object System.Windows.Forms.Label
$themeLabel.Text = "Apparence"
$themeLabel.SetBounds(28, 112, 150, 25)
$form.Controls.Add($themeLabel)

$theme = New-Object System.Windows.Forms.ComboBox
$theme.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList
[void]$theme.Items.Add("Sombre")
[void]$theme.Items.Add("Clair")
$theme.SelectedIndex = 0
$theme.SetBounds(200, 108, 260, 30)
$form.Controls.Add($theme)

$centerTaskbar = New-Object System.Windows.Forms.CheckBox
$centerTaskbar.Text = "Centrer les icones de la barre des taches"
$centerTaskbar.Checked = $true
$centerTaskbar.Enabled = $script:IsWindows11
$centerTaskbar.SetBounds(28, 156, 430, 28)
$form.Controls.Add($centerTaskbar)

$wallpaperLabel = New-Object System.Windows.Forms.Label
$wallpaperLabel.Text = "Fond d'ecran (facultatif)"
$wallpaperLabel.SetBounds(28, 202, 180, 25)
$form.Controls.Add($wallpaperLabel)

$wallpaperPath = New-Object System.Windows.Forms.TextBox
$wallpaperPath.ReadOnly = $true
$wallpaperPath.SetBounds(200, 198, 205, 28)
$form.Controls.Add($wallpaperPath)

$chooseWallpaper = New-Object System.Windows.Forms.Button
$chooseWallpaper.Text = "Choisir..."
$chooseWallpaper.SetBounds(414, 197, 78, 30)
$chooseWallpaper.Add_Click({
    $dialog = New-Object System.Windows.Forms.OpenFileDialog
    $dialog.Filter = "Images|*.jpg;*.jpeg;*.png;*.bmp"
    $dialog.Title = "Choisir un fond d'ecran"
    if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $wallpaperPath.Text = $dialog.FileName
    }
})
$form.Controls.Add($chooseWallpaper)

$apply = New-Object System.Windows.Forms.Button
$apply.Text = "Appliquer l'apparence"
$apply.SetBounds(28, 254, 205, 42)
$apply.BackColor = [System.Drawing.Color]::FromArgb(45, 115, 220)
$apply.ForeColor = [System.Drawing.Color]::White
$apply.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$apply.Add_Click({
    try {
        Save-Backup
        $light = if ($theme.SelectedIndex -eq 1) { 1 } else { 0 }
        Set-RegistryDword $script:PersonalizePath "AppsUseLightTheme" $light
        Set-RegistryDword $script:PersonalizePath "SystemUsesLightTheme" $light

        if ($script:IsWindows11) {
            $alignment = if ($centerTaskbar.Checked) { 1 } else { 0 }
            Set-RegistryDword $script:TaskbarPath "TaskbarAl" $alignment
        }
        if ($wallpaperPath.Text) {
            Set-DesktopWallpaper $wallpaperPath.Text
        }

        [System.Windows.Forms.MessageBox]::Show(
            "Les reglages ont ete appliques. Certaines modifications peuvent necessiter une deconnexion.",
            "WinMac",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information
        ) | Out-Null
    }
    catch {
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            "Erreur WinMac",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
})
$form.Controls.Add($apply)

$dock = New-Object System.Windows.Forms.Button
$dock.Text = "Ouvrir le dock"
$dock.SetBounds(244, 254, 115, 42)
$dock.Add_Click({ Open-Dock })
$form.Controls.Add($dock)

$restore = New-Object System.Windows.Forms.Button
$restore.Text = "Restaurer"
$restore.SetBounds(370, 254, 122, 42)
$restore.Add_Click({
    try {
        Restore-Backup
        [System.Windows.Forms.MessageBox]::Show(
            "Les reglages sauvegardes ont ete restaures.",
            "WinMac",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information
        ) | Out-Null
    }
    catch {
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            "Erreur WinMac",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
})
$form.Controls.Add($restore)

$note = New-Object System.Windows.Forms.Label
$note.Text = "Windows 10: le centrage natif n'est pas disponible. Le dock fonctionne sur les deux versions."
$note.ForeColor = [System.Drawing.Color]::DimGray
$note.SetBounds(28, 316, 465, 35)
$form.Controls.Add($note)

[void]$form.ShowDialog()
