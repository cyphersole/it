
# ============================================================
# LAPTOP DIAGNOSTIC CENTER PRO
# Windows 10 / 11 | PowerShell 5.1+
# ============================================================

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Speech
[System.Windows.Forms.Application]::EnableVisualStyles()

# ---------------- STARTUP PASSWORD ----------------
$loginForm = New-Object Windows.Forms.Form
$loginForm.Text = 'Laptop Diagnostic Center - Login'
$loginForm.Size = New-Object Drawing.Size(390,190)
$loginForm.StartPosition = 'CenterScreen'
$loginForm.FormBorderStyle = 'FixedDialog'
$loginForm.MaximizeBox = $false
$loginForm.MinimizeBox = $false
$loginForm.ControlBox = $false
$loginForm.BackColor = [Drawing.Color]::FromArgb(242,245,249)

$loginLabel = New-Object Windows.Forms.Label
$loginLabel.Text = 'Enter password to open the software'
$loginLabel.Location = New-Object Drawing.Point(25,20)
$loginLabel.Size = New-Object Drawing.Size(330,28)
$loginLabel.Font = New-Object Drawing.Font('Segoe UI',10,[Drawing.FontStyle]::Bold)
$loginForm.Controls.Add($loginLabel)

$passwordBox = New-Object Windows.Forms.TextBox
$passwordBox.Location = New-Object Drawing.Point(28,58)
$passwordBox.Size = New-Object Drawing.Size(320,28)
$passwordBox.UseSystemPasswordChar = $true
$passwordBox.Font = New-Object Drawing.Font('Segoe UI',11)
$loginForm.Controls.Add($passwordBox)

$loginError = New-Object Windows.Forms.Label
$loginError.Text = ''
$loginError.ForeColor = [Drawing.Color]::Firebrick
$loginError.Location = New-Object Drawing.Point(28,88)
$loginError.Size = New-Object Drawing.Size(320,22)
$loginForm.Controls.Add($loginError)

$loginButton = New-Object Windows.Forms.Button
$loginButton.Text = 'UNLOCK'
$loginButton.Location = New-Object Drawing.Point(118,116)
$loginButton.Size = New-Object Drawing.Size(130,32)
$loginButton.DialogResult = [Windows.Forms.DialogResult]::None
$loginButton.Add_Click({
    if ($passwordBox.Text -ceq '1011') {
        $loginForm.Tag = 'AUTHORIZED'
        $loginForm.Close()
    } else {
        $loginError.Text = 'Incorrect password. Try again.'
        $passwordBox.Clear()
        $passwordBox.Focus()
    }
}.GetNewClosure())
$loginForm.Controls.Add($loginButton)
$loginForm.AcceptButton = $loginButton
$passwordBox.Add_KeyDown({
    if ($_.KeyCode -eq [Windows.Forms.Keys]::Escape) {
        $loginForm.Tag = 'CANCELLED'
        $loginForm.Close()
    }
}.GetNewClosure())

[void]$loginForm.ShowDialog()
if ($loginForm.Tag -ne 'AUTHORIZED') {
    return
}
$passwordBox.Dispose()
$loginForm.Dispose()


$script:Log = New-Object 'System.Collections.Generic.List[string]'
$script:ReportPath = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Laptop_Diagnostic_Report.txt'
$script:ResultsList = $null
$script:StatusLabel = $null

# ---------------- LOG AND RESULTS ----------------

function Write-Log($message) {
    $line = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') | $message"
    [void]$script:Log.Add($line)
    try { Add-Content -LiteralPath $script:ReportPath -Value $line -ErrorAction Stop } catch {}
}

function Add-Result($name, $value) {
    $item = New-Object System.Windows.Forms.ListViewItem
    $item.Text = [string]$name
    [void]$item.SubItems.Add([string]$value)

    if ($script:ResultsList -and -not $script:ResultsList.IsDisposed) {
        [void]$script:ResultsList.Items.Add($item)
        $item.EnsureVisible()
    }

    Write-Log "$name : $value"
}

function Set-Status($message) {
    if ($script:StatusLabel -and -not $script:StatusLabel.IsDisposed) {
        $script:StatusLabel.Text = $message
        [Windows.Forms.Application]::DoEvents()
    }
}

# ---------------- KEYBOARD TEST ----------------

function Add-KBKey {
    param(
        [string]$Code,
        [string]$Caption,
        [int]$X,
        [int]$Y,
        [int]$Width = 43
    )

    $key = New-Object Windows.Forms.Label
    $key.Text = $Caption
    $key.Location = New-Object Drawing.Point($X,$Y)
    $key.Size = New-Object Drawing.Size($Width,43)
    $key.BorderStyle = 'FixedSingle'
    $key.BackColor = [Drawing.Color]::White
    $key.ForeColor = [Drawing.Color]::Black
    $key.TextAlign = 'MiddleCenter'
    $key.Font = New-Object Drawing.Font('Segoe UI',8,[Drawing.FontStyle]::Bold)

    $key.Tag = $Code
    $key.Cursor = [Windows.Forms.Cursors]::Hand
    $key.Add_Click({
        $code = [string]$this.Tag
        if ($code -eq 'Escape') {
            $script:KBEscCount++
            if ($script:KBLastLabel) {
                $script:KBLastLabel.Text = "ESC pressed: $script:KBEscCount / 4"
            }
            if ($script:KBEscCount -ge 4 -and $script:KBTestForm) {
                $script:KBTestForm.Close()
            }
            return
        }

        $script:KBEscCount = 0
        if ($script:KBLastLabel) { $script:KBLastLabel.Text = "Last key: $code" }
        if ($script:KBMap.ContainsKey($code) -and $script:KBMap[$code]) {
            $script:KBMap[$code].BackColor = [Drawing.Color]::LimeGreen
            $script:KBMap[$code].ForeColor = [Drawing.Color]::White
        }
        if ($script:KBCountLabel) {
            $detected = @($script:KBMap.Values | Where-Object {
                $_ -and $_.BackColor.ToArgb() -eq [Drawing.Color]::LimeGreen.ToArgb()
            }).Count
            $script:KBCountLabel.Text = "Keys detected: $detected"
        }
    })
    [void]$script:KBForm.Controls.Add($key)
    $script:KBMap[$Code] = $key
}

function Show-KeyboardTest {

    $script:KBMap = @{}
    $script:KBEscCount = 0
    $script:KBLastLabel = $null
    $script:KBCountLabel = $null
    $script:KBTestForm = $null
    $script:KBForm = New-Object Windows.Forms.Form
    $script:KBTestForm = $script:KBForm

    $f = $script:KBForm
    $f.Text = 'Laptop Keyboard Tester'
    $f.Size = New-Object Drawing.Size(1150,650)
    $f.MinimumSize = New-Object Drawing.Size(1050,600)
    $f.StartPosition = 'CenterScreen'
    $f.BackColor = [Drawing.Color]::FromArgb(239,243,248)
    $f.KeyPreview = $true

    $heading = New-Object Windows.Forms.Label
    $heading.Text = 'FULL KEYBOARD TEST'
    $heading.Location = New-Object Drawing.Point(20,10)
    $heading.Size = New-Object Drawing.Size(450,35)
    $heading.Font = New-Object Drawing.Font('Segoe UI',16,[Drawing.FontStyle]::Bold)
    $f.Controls.Add($heading)

    $count = New-Object Windows.Forms.Label
    $count.Text = 'Keys detected: 0'
    $count.Location = New-Object Drawing.Point(800,15)
    $count.Size = New-Object Drawing.Size(300,30)
    $count.Font = New-Object Drawing.Font('Segoe UI',12,[Drawing.FontStyle]::Bold)
    $script:KBCountLabel = $count
    $f.Controls.Add($count)

    $last = New-Object Windows.Forms.Label
    $last.Text = 'Last key: None'
    $last.Location = New-Object Drawing.Point(20,48)
    $last.Size = New-Object Drawing.Size(450,25)
    $script:KBLastLabel = $last
    $f.Controls.Add($last)

    $instruction = New-Object Windows.Forms.Label
    $instruction.Text = 'GREY/WHITE = NOT TESTED | GREEN = DETECTED | Press ESC 4 times to exit'
    $instruction.Location = New-Object Drawing.Point(20,76)
    $instruction.Size = New-Object Drawing.Size(900,25)
    $f.Controls.Add($instruction)

    # Function keys
    $functionKeys = @(
        @('Escape','ESC'),@('F1','F1'),@('F2','F2'),
        @('F3','F3'),@('F4','F4'),@('F5','F5'),
        @('F6','F6'),@('F7','F7'),@('F8','F8'),
        @('F9','F9'),@('F10','F10'),@('F11','F11'),
        @('F12','F12'),@('PrintScreen','PRTSC'),
        @('Scroll','SCRLK'),@('Pause','PAUSE')
    )

    $x = 15
    foreach ($k in $functionKeys) {
        Add-KBKey $k[0] $k[1] $x 112 62
        $x += 67
    }

    # Main keyboard layout
    $rows = @(
        @{
            Y=165
            Keys=@(
                @('Oemtilde','~',42),@('D1','1',42),@('D2','2',42),
                @('D3','3',42),@('D4','4',42),@('D5','5',42),
                @('D6','6',42),@('D7','7',42),@('D8','8',42),
                @('D9','9',42),@('D0','0',42),
                @('OemMinus','-',42),@('Oemplus','=',42),
                @('Back','BACK',75)
            )
        },
        @{
            Y=214
            Keys=@(
                @('Tab','TAB',65),@('Q','Q',42),@('W','W',42),
                @('E','E',42),@('R','R',42),@('T','T',42),
                @('Y','Y',42),@('U','U',42),@('I','I',42),
                @('O','O',42),@('P','P',42),
                @('OemOpenBrackets','[',42),
                @('OemCloseBrackets',']',42),@('OemPipe','\',75)
            )
        },
        @{
            Y=263
            Keys=@(
                @('CapsLock','CAPS',75),@('A','A',42),@('S','S',42),
                @('D','D',42),@('F','F',42),@('G','G',42),
                @('H','H',42),@('J','J',42),@('K','K',42),
                @('L','L',42),@('Oem1',';',42),@('Oem7',"'",42),
                @('Enter','ENTER',100)
            )
        },
        @{
            Y=312
            Keys=@(
                @('LShiftKey','SHIFT',95),@('Z','Z',42),@('X','X',42),
                @('C','C',42),@('V','V',42),@('B','B',42),
                @('N','N',42),@('M','M',42),
                @('Oemcomma',',',42),@('OemPeriod','.',42),
                @('OemQuestion','/',42),@('RShiftKey','SHIFT',95)
            )
        },
        @{
            Y=361
            Keys=@(
                @('LControlKey','CTRL',65),@('LWin','WIN',48),
                @('LMenu','ALT',48),@('Space','SPACE',235),
                @('RMenu','ALT',48),@('RWin','WIN',48),
                @('RControlKey','CTRL',65)
            )
        }
    )

    foreach ($row in $rows) {
        $x = 15
        foreach ($k in $row.Keys) {
            Add-KBKey $k[0] $k[1] $x $row.Y $k[2]
            $x += $k[2] + 4
        }
    }

    # Navigation
    $nav = @(
        @('Insert','INS',15,420),@('Home','HOME',82,420),
        @('PageUp','PGUP',149,420),@('Delete','DEL',15,469),
        @('End','END',82,469),@('Next','PGDN',149,469),
        @('Left','LEFT',15,518),@('Down','DOWN',82,518),
        @('Up','UP',149,518),@('Right','RIGHT',216,518)
    )

    foreach ($k in $nav) {
        Add-KBKey $k[0] $k[1] $k[2] $k[3] 62
    }

    # Numeric keypad
    $numpad = @(
        @('NumLock','NUM',850,165),@('Divide','/',916,165),
        @('Multiply','*',982,165),@('Subtract','-',1048,165),
        @('NumPad7','7',850,214),@('NumPad8','8',916,214),
        @('NumPad9','9',982,214),@('Add','+',1048,214),
        @('NumPad4','4',850,263),@('NumPad5','5',916,263),
        @('NumPad6','6',982,263),@('NumPad1','1',850,312),
        @('NumPad2','2',916,312),@('NumPad3','3',982,312),
        @('NumPad0','0',850,361),@('Decimal','.',916,361),
        @('Return','ENTER',982,361)
    )

    foreach ($k in $numpad) {
        Add-KBKey $k[0] $k[1] $k[2] $k[3] 62
    }

    $reset = New-Object Windows.Forms.Button
    $reset.Text = 'RESET'
    $reset.Location = New-Object Drawing.Point(900,440)
    $reset.Size = New-Object Drawing.Size(150,40)
    $reset.BackColor = [Drawing.Color]::FromArgb(35,105,170)
    $reset.ForeColor = [Drawing.Color]::White
    $reset.Add_Click({
        foreach ($key in $script:KBMap.Values) {
            $key.BackColor = [Drawing.Color]::White
            $key.ForeColor = [Drawing.Color]::Black
        }
        if ($script:KBCountLabel) { $script:KBCountLabel.Text = 'Keys detected: 0' }
        if ($script:KBLastLabel) { $script:KBLastLabel.Text = 'Last key: None' }
        $script:KBEscCount = 0
    })
    $f.Controls.Add($reset)

    $f.Add_KeyDown({
        param($sender, $e)

        if (-not $script:KBLastLabel -or -not $script:KBCountLabel -or -not $script:KBMap) {
            return
        }

        $code = [string]$e.KeyCode

        if ($code -eq 'Escape') {
            $script:KBEscCount++
            $script:KBLastLabel.Text = "ESC pressed: $script:KBEscCount / 4"
            if ($script:KBEscCount -ge 4) {
                $sender.Close()
            }
            $e.Handled = $true
            $e.SuppressKeyPress = $true
            return
        }

        $script:KBEscCount = 0
        $script:KBLastLabel.Text = "Last key: $code"

        $keysToLight = @($code)
        switch ($code) {
            'ShiftKey'   { $keysToLight = @('LShiftKey', 'RShiftKey') }
            'ControlKey' { $keysToLight = @('LControlKey', 'RControlKey') }
            'Menu'       { $keysToLight = @('LMenu', 'RMenu') }
        }

        foreach ($keyCode in $keysToLight) {
            if ($script:KBMap.ContainsKey($keyCode) -and $script:KBMap[$keyCode]) {
                $script:KBMap[$keyCode].BackColor = [Drawing.Color]::LimeGreen
                $script:KBMap[$keyCode].ForeColor = [Drawing.Color]::White
            }
        }

        $detected = @($script:KBMap.Values | Where-Object {
            $_ -and $_.BackColor.ToArgb() -eq [Drawing.Color]::LimeGreen.ToArgb()
        }).Count
        $script:KBCountLabel.Text = "Keys detected: $detected"

        $e.Handled = $true
        $e.SuppressKeyPress = $true
    })

    [void]$f.ShowDialog()
    $script:KBTestForm = $null
    $script:KBLastLabel = $null
    $script:KBCountLabel = $null
    Add-Result 'Keyboard Test' 'Interactive key detection completed'
}

# ---------------- MOUSE TEST ----------------

function Show-MouseTest {

    $f = New-Object Windows.Forms.Form
    $f.Text = 'Mouse Diagnostic Test'
    $f.Size = New-Object Drawing.Size(650,420)
    $f.StartPosition = 'CenterScreen'
    $f.BackColor = [Drawing.Color]::White

    $info = New-Object Windows.Forms.Label
    $info.Text = 'Click mouse buttons, right-click and scroll'
    $info.Dock = 'Top'
    $info.Height = 60
    $info.TextAlign = 'MiddleCenter'
    $info.Font = New-Object Drawing.Font('Segoe UI',13,[Drawing.FontStyle]::Bold)
    $f.Controls.Add($info)

    $panel = New-Object Windows.Forms.Panel
    $panel.Dock = 'Fill'
    $panel.BackColor = [Drawing.Color]::FromArgb(235,240,245)
    $f.Controls.Add($panel)

    $panel.Add_MouseDown({
        $info.Text = "Detected mouse button: $($_.Button)"
    })

    $panel.Add_MouseWheel({
        $info.Text = "Scroll detected: $($_.Delta)"
    })

    $left = New-Object Windows.Forms.Button
    $left.Text = 'LEFT CLICK'
    $left.Location = New-Object Drawing.Point(70,100)
    $left.Size = New-Object Drawing.Size(140,65)
    $left.Add_Click({$info.Text = 'Left click detected'})
    $panel.Controls.Add($left)

    $right = New-Object Windows.Forms.Button
    $right.Text = 'RIGHT CLICK'
    $right.Location = New-Object Drawing.Point(230,100)
    $right.Size = New-Object Drawing.Size(140,65)
    $right.Add_MouseDown({
        if ($_.Button -eq [Windows.Forms.MouseButtons]::Right) {
            $info.Text = 'Right click detected'
        }
    })
    $panel.Controls.Add($right)

    $middle = New-Object Windows.Forms.Button
    $middle.Text = 'MIDDLE BUTTON'
    $middle.Location = New-Object Drawing.Point(390,100)
    $middle.Size = New-Object Drawing.Size(140,65)
    $middle.Add_MouseDown({
        if ($_.Button -eq [Windows.Forms.MouseButtons]::Middle) {
            $info.Text = 'Middle click detected'
        }
    })
    $panel.Controls.Add($middle)

    $panel.Add_MouseWheel({
        $info.Text = 'Mouse wheel detected'
    })

    [void]$f.ShowDialog()
    Add-Result 'Mouse Test' 'Interactive test completed'
}

# ---------------- DISPLAY RGB TEST ----------------

function Show-DisplayTest {

    $f = New-Object Windows.Forms.Form
    $f.Text = 'Display RGB Test'
    $f.WindowState = 'Maximized'
    $f.FormBorderStyle = 'None'
    $f.KeyPreview = $true

    $colors = @(
        [Drawing.Color]::White,
        [Drawing.Color]::Black,
        [Drawing.Color]::Red,
        [Drawing.Color]::Green,
        [Drawing.Color]::Blue,
        [Drawing.Color]::Yellow,
        [Drawing.Color]::Cyan,
        [Drawing.Color]::Magenta,
        [Drawing.Color]::Gray
    )

    $names = @(
        'WHITE - CHECK DARK SPOTS AND MARKS',
        'BLACK - CHECK BRIGHT PIXELS',
        'RED - COLOR PIXEL TEST',
        'GREEN - COLOR PIXEL TEST',
        'BLUE - COLOR PIXEL TEST',
        'YELLOW - COLOR TEST',
        'CYAN - COLOR TEST',
        'MAGENTA - COLOR TEST',
        'GRAY - SCREEN UNIFORMITY TEST'
    )

    $script:DisplayIndex = 0
    $f.BackColor = $colors[0]

    $info = New-Object Windows.Forms.Label
    $info.Dock = 'Bottom'
    $info.Height = 48
    $info.BackColor = [Drawing.Color]::FromArgb(220,220,220)
    $info.ForeColor = [Drawing.Color]::Black
    $info.TextAlign = 'MiddleCenter'
    $info.Font = New-Object Drawing.Font('Segoe UI',12,[Drawing.FontStyle]::Bold)
    $info.Text = "$($names[0]) | SPACE/RIGHT = NEXT | LEFT = PREVIOUS | ESC = EXIT"
    $f.Controls.Add($info)

    $f.Add_KeyDown({
        if ($_.KeyCode -eq [Windows.Forms.Keys]::Escape) {
            $f.Close()
        }
        elseif ($_.KeyCode -eq [Windows.Forms.Keys]::Space -or
                $_.KeyCode -eq [Windows.Forms.Keys]::Right) {

            $script:DisplayIndex = ($script:DisplayIndex + 1) % $colors.Count
            $f.BackColor = $colors[$script:DisplayIndex]
            $info.Text = "$($names[$script:DisplayIndex]) | SPACE/RIGHT = NEXT | LEFT = PREVIOUS | ESC = EXIT"
        }
        elseif ($_.KeyCode -eq [Windows.Forms.Keys]::Left) {
            $script:DisplayIndex = ($script:DisplayIndex - 1 + $colors.Count) % $colors.Count
            $f.BackColor = $colors[$script:DisplayIndex]
            $info.Text = "$($names[$script:DisplayIndex]) | SPACE/RIGHT = NEXT | LEFT = PREVIOUS | ESC = EXIT"
        }
    })

    [void]$f.ShowDialog()
    Add-Result 'Display Test' 'RGB visual inspection completed'
}

# ---------------- MAIN DIAGNOSTICS ----------------

function Invoke-Diagnostic {
    param(
        [string]$Name,
        [switch]$KeepResults
    )

    if (-not $KeepResults) {
        $script:ResultsList.Items.Clear()
    }

    Set-Status "Running $Name..."

    try {
        switch ($Name) {

            'SYSTEM INFORMATION' {
                $cs = Get-CimInstance Win32_ComputerSystem
                $os = Get-CimInstance Win32_OperatingSystem
                $cpu = Get-CimInstance Win32_Processor
                $bios = Get-CimInstance Win32_BIOS
                $board = Get-CimInstance Win32_BaseBoard
                $product = Get-CimInstance Win32_ComputerSystemProduct

                Add-Result 'Computer Name' $env:COMPUTERNAME
                Add-Result 'Manufacturer' $cs.Manufacturer
                Add-Result 'Model' $cs.Model
                Add-Result 'System Type' $cs.SystemType
                Add-Result 'Laptop Serial Number' $product.IdentifyingNumber
                Add-Result 'System UUID' $product.UUID
                Add-Result 'Windows' $os.Caption
                Add-Result 'Windows Version' $os.Version
                Add-Result 'Build Number' $os.BuildNumber
                Add-Result 'Architecture' $os.OSArchitecture
                Add-Result 'Processor' $cpu.Name
                Add-Result 'CPU Cores' $cpu.NumberOfCores
                Add-Result 'CPU Threads' $cpu.NumberOfLogicalProcessors
                Add-Result 'Motherboard' $board.Product
                Add-Result 'Motherboard Serial' $board.SerialNumber
                Add-Result 'BIOS Version' $bios.SMBIOSBIOSVersion
                Add-Result 'BIOS Serial Number' $bios.SerialNumber
                Add-Result 'Total RAM' ("{0:N2} GB" -f ($cs.TotalPhysicalMemory / 1GB))
                Add-Result 'Last Boot' $os.LastBootUpTime
            }

            'CPU TEST' {
                Get-CimInstance Win32_Processor | ForEach-Object {
                    Add-Result 'Processor' $_.Name
                    Add-Result 'Cores' $_.NumberOfCores
                    Add-Result 'Threads' $_.NumberOfLogicalProcessors
                    Add-Result 'Current Clock' "$($_.CurrentClockSpeed) MHz"
                    Add-Result 'Max Clock' "$($_.MaxClockSpeed) MHz"
                    Add-Result 'CPU Load' "$($_.LoadPercentage)%"
                    Add-Result 'Status' $_.Status
                }
            }

            'RAM TEST' {
                $os = Get-CimInstance Win32_OperatingSystem
                $modules = @(Get-CimInstance Win32_PhysicalMemory)

                Add-Result 'Total RAM' ("{0:N2} GB" -f ($os.TotalVisibleMemorySize / 1MB))
                Add-Result 'Free RAM' ("{0:N2} GB" -f ($os.FreePhysicalMemory / 1MB))
                Add-Result 'Memory Modules' $modules.Count

                foreach ($m in $modules) {
                    Add-Result 'RAM Module' "$([math]::Round($m.Capacity/1GB,2)) GB | $($m.Speed) MHz | $($m.Manufacturer)"
                }

                Add-Result 'Test Type' 'Information check, not a memory stress test'
            }

            'SSD / HDD TEST' {
                $disks = @(Get-CimInstance Win32_DiskDrive)

                foreach ($d in $disks) {
                    Add-Result 'Drive' $d.Model
                    Add-Result 'Capacity' ("{0:N2} GB" -f ($d.Size/1GB))
                    Add-Result 'Interface' $d.InterfaceType
                    Add-Result 'Device Status' $d.Status
                }

                if (Get-Command Get-PhysicalDisk -ErrorAction SilentlyContinue) {
                    Get-PhysicalDisk -ErrorAction SilentlyContinue | ForEach-Object {
                        Add-Result 'Disk Health' "$($_.FriendlyName) | $($_.HealthStatus)"
                        Add-Result 'Operational Status' ($_.OperationalStatus -join ', ')
                    }
                }
            }

            'BATTERY TEST' {
                $batteries = @(Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue)

                if ($batteries.Count -eq 0) {
                    Add-Result 'Battery' 'No battery detected'
                }

                foreach ($b in $batteries) {
                    Add-Result 'Battery Name' $b.Name
                    Add-Result 'Charge' "$($b.EstimatedChargeRemaining)%"
                    Add-Result 'Battery Status' $b.BatteryStatus
                    Add-Result 'Estimated Runtime' $b.EstimatedRunTime
                }

                $batteryFile = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Battery_Report.html'
                powercfg /batteryreport /output "$batteryFile" 2>&1 | Out-Null

                if (Test-Path $batteryFile) {
                    Add-Result 'Battery Report' $batteryFile
                }
            }

            'USB TEST' {
                $devices = @(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue |
                    Where-Object {$_.InstanceId -like 'USB*'})

                Add-Result 'USB Devices Found' $devices.Count

                foreach ($d in $devices) {
                    Add-Result 'USB Device' "$($d.FriendlyName) | $($d.Status)"
                }
            }

            'WIFI TEST' {
                $adapters = @(Get-NetAdapter -ErrorAction SilentlyContinue |
                    Where-Object {$_.Name -match 'Wi-Fi|Wireless|WLAN' -or $_.InterfaceDescription -match 'Wireless|Wi-Fi'})

                if ($adapters.Count -eq 0) {
                    Add-Result 'Wi-Fi' 'Adapter not detected'
                }

                foreach ($a in $adapters) {
                    Add-Result 'Adapter' $a.Name
                    Add-Result 'Status' $a.Status
                    Add-Result 'Speed' $a.LinkSpeed
                    Add-Result 'MAC Address' $a.MacAddress
                }

                Get-NetConnectionProfile -ErrorAction SilentlyContinue | ForEach-Object {
                    Add-Result 'Network' "$($_.Name) | $($_.IPv4Connectivity)"
                }
            }

            'BLUETOOTH TEST' {
                $devices = @(Get-PnpDevice -Class Bluetooth -ErrorAction SilentlyContinue)
                Add-Result 'Bluetooth Devices' $devices.Count

                foreach ($d in $devices) {
                    Add-Result 'Bluetooth Device' "$($d.FriendlyName) | $($d.Status)"
                }
            }

            'DISPLAY INFORMATION' {
                Get-CimInstance Win32_VideoController | ForEach-Object {
                    Add-Result 'Graphics Card' $_.Name
                    Add-Result 'Driver Version' $_.DriverVersion
                    Add-Result 'Resolution' "$($_.CurrentHorizontalResolution) x $($_.CurrentVerticalResolution)"
                    Add-Result 'Refresh Rate' "$($_.CurrentRefreshRate) Hz"
                    Add-Result 'Adapter RAM' $_.AdapterRAM
                }
            }

            'KEYBOARD TEST' {
                Show-KeyboardTest
            }

            'MOUSE TEST' {
                Show-MouseTest
            }

            'DISPLAY RGB TEST' {
                Show-DisplayTest
            }

            'SPEAKER TEST' {
                $f = New-Object Windows.Forms.Form
                $f.Text = 'Speaker Test'
                $f.Size = New-Object Drawing.Size(400,180)
                $f.StartPosition = 'CenterScreen'

                $b = New-Object Windows.Forms.Button
                $b.Text = 'PLAY TEST SOUND'
                $b.Dock = 'Fill'
                $b.Add_Click({
                    [System.Media.SystemSounds]::Beep.Play()
                })
                $f.Controls.Add($b)
                [void]$f.ShowDialog()

                Add-Result 'Speaker Test' 'Listen and verify sound manually'
            }

            'MICROPHONE TEST' {
                Start-Process 'ms-settings:sound'
                Add-Result 'Microphone' 'Windows sound settings opened'
                Add-Result 'Instruction' 'Select input and test microphone manually'
            }

            'WEBCAM TEST' {
                Start-Process 'microsoft.windows.camera:'
                Add-Result 'Webcam' 'Camera application opened'
                Add-Result 'Instruction' 'Check live camera preview manually'
            }

            'TOUCHPAD TEST' {
                Start-Process 'ms-settings:devices-touchpad'
                Add-Result 'Touchpad' 'Touchpad settings opened'
                Add-Result 'Instruction' 'Test gestures and clicks manually'
            }
        }

        Set-Status "$Name completed"
    }
    catch {
        Add-Result 'ERROR' $_.Exception.Message
        Set-Status "$Name failed - check results"
    }
}

# ---------------- MAIN WINDOW ----------------

$form = New-Object Windows.Forms.Form
$form.Text = 'Laptop Diagnostic Center Pro'
$form.Size = New-Object Drawing.Size(1150,780)
$form.MinimumSize = New-Object Drawing.Size(1000,650)
$form.StartPosition = 'CenterScreen'
$form.BackColor = [Drawing.Color]::FromArgb(242,245,249)
$form.Font = New-Object Drawing.Font('Segoe UI',9)

$header = New-Object Windows.Forms.Panel
$header.Dock = 'Top'
$header.Height = 78
$header.BackColor = [Drawing.Color]::FromArgb(25,42,66)
$form.Controls.Add($header)

$title = New-Object Windows.Forms.Label
$title.Text = 'LAPTOP DIAGNOSTIC CENTER PRO'
$title.ForeColor = [Drawing.Color]::White
$title.Font = New-Object Drawing.Font('Segoe UI',19,[Drawing.FontStyle]::Bold)
$title.Location = New-Object Drawing.Point(22,18)
$title.AutoSize = $true
$header.Controls.Add($title)

$menu = New-Object Windows.Forms.FlowLayoutPanel
$menu.Location = New-Object Drawing.Point(15,95)
$menu.Size = New-Object Drawing.Size(270,610)
$menu.Anchor = 'Top,Bottom,Left'
$menu.AutoScroll = $true
$menu.BackColor = [Drawing.Color]::White
$form.Controls.Add($menu)

$main = New-Object Windows.Forms.Panel
$main.Location = New-Object Drawing.Point(300,95)
$main.Size = New-Object Drawing.Size(820,610)
$main.Anchor = 'Top,Bottom,Left,Right'
$main.BackColor = [Drawing.Color]::White
$form.Controls.Add($main)

$heading = New-Object Windows.Forms.Label
$heading.Text = 'TEST RESULTS / DIAGNOSTICS'
$heading.Location = New-Object Drawing.Point(20,15)
$heading.Size = New-Object Drawing.Size(600,35)
$heading.Font = New-Object Drawing.Font('Segoe UI',15,[Drawing.FontStyle]::Bold)
$main.Controls.Add($heading)

$list = New-Object Windows.Forms.ListView
$list.Location = New-Object Drawing.Point(20,60)
$list.Size = New-Object Drawing.Size(775,455)
$list.Anchor = 'Top,Bottom,Left,Right'
$list.View = 'Details'
$list.FullRowSelect = $true
$list.GridLines = $true
$list.HideSelection = $false
[void]$list.Columns.Add('TEST / COMPONENT',250)
[void]$list.Columns.Add('RESULT / INFORMATION',490)
$main.Controls.Add($list)
$script:ResultsList = $list

$status = New-Object Windows.Forms.Label
$status.Text = 'READY - SELECT A TEST FROM LEFT MENU'
$status.Location = New-Object Drawing.Point(20,535)
$status.Size = New-Object Drawing.Size(760,30)
$status.ForeColor = [Drawing.Color]::DarkBlue
$status.Font = New-Object Drawing.Font('Segoe UI',10,[Drawing.FontStyle]::Bold)
$main.Controls.Add($status)
$script:StatusLabel = $status

# ---------------- BUTTON CREATION ----------------

function Add-TestButton($name) {

    $b = New-Object Windows.Forms.Button
    $b.Text = $name
    $b.Tag = $name
    $b.Size = New-Object Drawing.Size(245,37)
    $b.Margin = New-Object Windows.Forms.Padding(8,4,8,4)
    $b.BackColor = [Drawing.Color]::FromArgb(35,105,170)
    $b.ForeColor = [Drawing.Color]::White
    $b.FlatStyle = 'Flat'
    $b.FlatAppearance.BorderSize = 0
    $b.Cursor = [Windows.Forms.Cursors]::Hand

    $b.Add_Click({
        $selected = [string]$this.Tag

        if ($selected -eq 'ALL SYSTEM TESTS') {
            $script:ResultsList.Items.Clear()

            $tests = @(
                'SYSTEM INFORMATION',
                'CPU TEST',
                'RAM TEST',
                'SSD / HDD TEST',
                'BATTERY TEST',
                'USB TEST',
                'WIFI TEST',
                'BLUETOOTH TEST',
                'DISPLAY INFORMATION'
            )

            foreach ($t in $tests) {
                Invoke-Diagnostic $t -KeepResults
            }

            Set-Status 'ALL SYSTEM TESTS COMPLETED'
        }
        else {
            Invoke-Diagnostic $selected
        }
    })

    [void]$menu.Controls.Add($b)
}

$testNames = @(
    'SYSTEM INFORMATION',
    'CPU TEST',
    'RAM TEST',
    'SSD / HDD TEST',
    'BATTERY TEST',
    'USB TEST',
    'WIFI TEST',
    'BLUETOOTH TEST',
    'DISPLAY INFORMATION',
    'KEYBOARD TEST',
    'MOUSE TEST',
    'DISPLAY RGB TEST',
    'SPEAKER TEST',
    'MICROPHONE TEST',
    'WEBCAM TEST',
    'TOUCHPAD TEST',
    'ALL SYSTEM TESTS'
)

foreach ($n in $testNames) {
    Add-TestButton $n
}


# ---------------- WINDOWS ACTIVATION SHORTCUT ----------------
# Opens a separate elevated PowerShell window and runs Microsoft's
# built-in online activation command. A valid Windows digital/product
# license is still required.
$winActButton = New-Object Windows.Forms.Button
$winActButton.Text = 'WINDOWS ACTIVATION'
$winActButton.Size = New-Object Drawing.Size(245,38)
$winActButton.Margin = New-Object Windows.Forms.Padding(8,8,8,4)
$winActButton.BackColor = [Drawing.Color]::FromArgb(80,95,115)
$winActButton.ForeColor = [Drawing.Color]::White
$winActButton.FlatStyle = 'Flat'
$winActButton.Add_Click({
    try {
        $activationCommand = 'Write-Host "Attempting official Windows online activation..." -ForegroundColor Cyan; $slmgr = Join-Path $env:windir "System32\slmgr.vbs"; if (Test-Path -LiteralPath $slmgr) { & (Join-Path $env:windir "System32\cscript.exe") //nologo $slmgr /ato } else { Write-Host "Windows licensing script was not found." -ForegroundColor Red }; Write-Host "`nPress Enter to close this window."; [void](Read-Host)'
        Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList @(
            '-NoLogo',
            '-NoProfile',
            '-NoExit',
            '-ExecutionPolicy', 'Bypass',
            '-Command', $activationCommand
        )
        Add-Result 'Windows Activation' 'Started official activation in a separate elevated PowerShell window'
        Set-Status 'Windows activation command started in new PowerShell window'
    }
    catch {
        Add-Result 'Windows Activation ERROR' $_.Exception.Message
        Set-Status "Could not start activation: $($_.Exception.Message)"
    }
})
[void]$menu.Controls.Add($winActButton)

# ---------------- REPORT BUTTON ----------------

$reportButton = New-Object Windows.Forms.Button
$reportButton.Text = 'EXPORT REPORT'
$reportButton.Size = New-Object Drawing.Size(245,38)
$reportButton.Margin = New-Object Windows.Forms.Padding(8,8,8,4)
$reportButton.BackColor = [Drawing.Color]::FromArgb(25,135,85)
$reportButton.ForeColor = [Drawing.Color]::White
$reportButton.FlatStyle = 'Flat'

$reportButton.Add_Click({
    try {
        $script:Log | Set-Content -LiteralPath $script:ReportPath
        Start-Process notepad.exe -ArgumentList "`"$script:ReportPath`""
        Set-Status "Report saved: $script:ReportPath"
    }
    catch {
        Set-Status 'Report export failed'
    }
})
[void]$menu.Controls.Add($reportButton)

# ---------------- CLEAR BUTTON ----------------

$clearButton = New-Object Windows.Forms.Button
$clearButton.Text = 'CLEAR RESULTS'
$clearButton.Size = New-Object Drawing.Size(245,38)
$clearButton.Margin = New-Object Windows.Forms.Padding(8,4,8,4)
$clearButton.BackColor = [Drawing.Color]::FromArgb(180,65,65)
$clearButton.ForeColor = [Drawing.Color]::White
$clearButton.FlatStyle = 'Flat'

$clearButton.Add_Click({
    $script:ResultsList.Items.Clear()
    $script:Log.Clear()
    Set-Status 'Results cleared'
})
[void]$menu.Controls.Add($clearButton)

# ---------------- START APPLICATION ----------------

Write-Log 'Laptop Diagnostic Center started'
Set-Status 'READY - SELECT A TEST'

[void]$form.ShowDialog()
