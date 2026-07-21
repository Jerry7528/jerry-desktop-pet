param(
    [switch]$SelfTest,
    [switch]$SmokeTest
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.Xaml
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName Microsoft.VisualBasic

$petRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$assetPaths = @{
    Default = Join-Path $petRoot 'assets\jerry-codex.png'
    Bow = Join-Path $petRoot 'assets\jerry-codex-bow.png'
    CurtainBow = Join-Path $petRoot 'assets\jerry-codex-curtain-bow.png'
    Wave = Join-Path $petRoot 'assets\jerry-codex-wave.png'
    Celebrate = Join-Path $petRoot 'assets\jerry-codex-celebrate.png'
}
$stringsPath = Join-Path $petRoot 'strings.zh-CN.json'

foreach ($assetName in $assetPaths.Keys) {
    if (-not (Test-Path -LiteralPath $assetPaths[$assetName])) {
        throw "Missing pet asset: $($assetPaths[$assetName])"
    }
}
if (-not (Test-Path -LiteralPath $stringsPath)) {
    throw "Missing UI strings: $stringsPath"
}

$ui = Get-Content -Raw -Encoding UTF8 -LiteralPath $stringsPath | ConvertFrom-Json

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Codex Jerry Pet"
        Width="280" Height="390"
        WindowStyle="None" AllowsTransparency="True" Background="{x:Null}"
        ResizeMode="NoResize" Topmost="True" ShowInTaskbar="False"
        UseLayoutRounding="True" SnapsToDevicePixels="True">
    <Grid x:Name="Root">
        <Grid x:Name="PetSurface" Width="265" Height="330"
              HorizontalAlignment="Center" VerticalAlignment="Bottom"
              Cursor="Hand" RenderTransformOrigin="0.5,0.86">
            <Image x:Name="PetImage" Stretch="Uniform" SnapsToDevicePixels="True" />
            <Canvas x:Name="EyeLayer" Width="265" Height="330" IsHitTestVisible="False">
                <Grid x:Name="EyeRig" Width="10" Height="14" Canvas.Left="176" Canvas.Top="83"
                      RenderTransformOrigin="0.5,0.5">
                    <Grid.RenderTransform>
                        <RotateTransform Angle="-18" />
                    </Grid.RenderTransform>
                    <Ellipse Fill="#FFFDF8" Stroke="#181818" StrokeThickness="1.2" />
                    <Ellipse x:Name="EyePupil" Width="4.2" Height="6.2" Fill="#171717"
                             HorizontalAlignment="Center" VerticalAlignment="Center" />
                    <Ellipse x:Name="EyeGlint" Width="1.5" Height="1.5" Fill="White"
                             HorizontalAlignment="Center" VerticalAlignment="Center" Margin="-1,-2,0,0" />
                </Grid>
                <Border x:Name="BlinkLid" Width="11" Height="11" Canvas.Left="175.5" Canvas.Top="84"
                        CornerRadius="6" Background="#C98249" BorderBrush="#171717"
                        BorderThickness="0,0,0,1.4" Visibility="Collapsed"
                        RenderTransformOrigin="0.5,0.5">
                    <Border.RenderTransform>
                        <RotateTransform Angle="-18" />
                    </Border.RenderTransform>
                </Border>
            </Canvas>
            <Border x:Name="HintPill" HorizontalAlignment="Center" VerticalAlignment="Bottom"
                    Margin="0,0,0,2" Padding="11,5" CornerRadius="12"
                    Background="#E9131719" BorderBrush="#805DF0BD" BorderThickness="1"
                    Opacity="0">
                <TextBlock x:Name="HintText" Foreground="#F2F7F5" FontSize="11"
                           Text="&#x53CC;&#x51FB;&#x4E92;&#x52A8;  &#xB7;  &#x53F3;&#x952E;&#x83DC;&#x5355;" />
            </Border>
        </Grid>

        <Border x:Name="Bubble" Width="256" MaxHeight="110"
                HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,2,3,0"
                Padding="14,11" CornerRadius="15"
                Background="#F7FDFB" BorderBrush="#7A32D99A" BorderThickness="2"
                Visibility="Collapsed">
            <Border.Effect>
                <DropShadowEffect Color="#55101917" BlurRadius="12" ShadowDepth="3" Opacity="0.35" />
            </Border.Effect>
            <TextBlock x:Name="BubbleText" Foreground="#15231E" FontSize="13"
                       TextWrapping="Wrap" LineHeight="19" />
        </Border>

        <Border x:Name="StatusPill" HorizontalAlignment="Left" VerticalAlignment="Top"
                Margin="8,6,0,0" Padding="10,5" CornerRadius="11"
                Background="#E915191B" BorderBrush="#724DE8AF" BorderThickness="1"
                Visibility="Collapsed">
            <TextBlock x:Name="StatusText" Foreground="#74F6C4" FontSize="11" FontWeight="SemiBold" />
        </Border>
    </Grid>
</Window>
'@

$xmlReader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($xmlReader)
$root = $window.FindName('Root')
$petSurface = $window.FindName('PetSurface')
$petImage = $window.FindName('PetImage')
$eyeLayer = $window.FindName('EyeLayer')
$eyeRig = $window.FindName('EyeRig')
$eyePupil = $window.FindName('EyePupil')
$eyeGlint = $window.FindName('EyeGlint')
$blinkLid = $window.FindName('BlinkLid')
$bubble = $window.FindName('Bubble')
$bubbleText = $window.FindName('BubbleText')
$hintPill = $window.FindName('HintPill')
$statusPill = $window.FindName('StatusPill')
$statusText = $window.FindName('StatusText')

function Import-PetBitmap {
    param([string]$Path)
    $image = New-Object Windows.Media.Imaging.BitmapImage
    $image.BeginInit()
    $image.CacheOption = [Windows.Media.Imaging.BitmapCacheOption]::OnLoad
    $image.UriSource = New-Object Uri($Path, [UriKind]::Absolute)
    $image.EndInit()
    $image.Freeze()
    return $image
}

$petBitmaps = @{}
foreach ($assetName in $assetPaths.Keys) {
    $petBitmaps[$assetName] = Import-PetBitmap -Path $assetPaths[$assetName]
}
$petImage.Source = $petBitmaps.Default

if ($SelfTest) {
    $requiredControls = @($root, $petSurface, $petImage, $eyeLayer, $eyeRig, $eyePupil, $eyeGlint, $blinkLid, $bubble, $bubbleText, $hintPill, $statusPill, $statusText)
    if ($requiredControls -contains $null) {
        throw 'Self-test failed: one or more XAML controls are missing.'
    }
    [PSCustomObject]@{
        Result = 'OK'
        Images = $petBitmaps.Count
        PixelWidth = $petBitmaps.Default.PixelWidth
        PixelHeight = $petBitmaps.Default.PixelHeight
        MessageCount = @($ui.messages).Count
        TipCount = @($ui.tips).Count
    }
    return
}

$createdNew = $false
$mutexName = 'Local\CodexJerryDesktopPet'
if ($SmokeTest) { $mutexName = 'Local\CodexJerryDesktopPetSmokeTest' }
$mutex = New-Object Threading.Mutex($true, $mutexName, [ref]$createdNew)
if (-not $createdNew) {
    [System.Windows.MessageBox]::Show($ui.alreadyRunning, $ui.title) | Out-Null
    return
}

$script:phase = 0.0
$script:direction = -1.0
$script:roaming = $false
$script:scale = 1.0
$script:focusEnd = $null
$script:focusLabel = ''
$script:closing = $false
$script:currentPose = 'Default'
$script:actionName = $null
$script:actionStarted = [DateTime]::MinValue
$script:actionDuration = 0.0
$script:resumeRoaming = $false
$script:autoActions = $true
$script:nextActionAt = [DateTime]::Now.AddSeconds((Get-Random -Minimum 12 -Maximum 24))
$script:nextBlinkAt = [DateTime]::Now.AddMilliseconds((Get-Random -Minimum 1600 -Maximum 4200))
$script:blinkEnd = [DateTime]::MinValue

$flipTransform = New-Object Windows.Media.ScaleTransform(1, 1)
$rotateTransform = New-Object Windows.Media.RotateTransform(0)
$bobTransform = New-Object Windows.Media.TranslateTransform(0, 0)
$transformGroup = New-Object Windows.Media.TransformGroup
[void]$transformGroup.Children.Add($flipTransform)
[void]$transformGroup.Children.Add($rotateTransform)
[void]$transformGroup.Children.Add($bobTransform)
$petSurface.RenderTransform = $transformGroup
$eyePupilTransform = New-Object Windows.Media.TranslateTransform(0, 0)
$eyeGlintTransform = New-Object Windows.Media.TranslateTransform(0, 0)
$eyePupil.RenderTransform = $eyePupilTransform
$eyeGlint.RenderTransform = $eyeGlintTransform

$bubbleTimer = New-Object Windows.Threading.DispatcherTimer
$bubbleTimer.Interval = [TimeSpan]::FromSeconds(4)
$bubbleTimer.Add_Tick({
    $bubbleTimer.Stop()
    $bubble.Visibility = [Windows.Visibility]::Collapsed
})

function Show-Bubble {
    param(
        [Parameter(Mandatory = $true)][string]$Text,
        [double]$Seconds = 4.5
    )
    $bubbleTimer.Stop()
    $bubbleText.Text = $Text
    $bubble.Visibility = [Windows.Visibility]::Visible
    $bubbleTimer.Interval = [TimeSpan]::FromSeconds($Seconds)
    $bubbleTimer.Start()
}

function Show-RandomMessage {
    $message = Get-Random -InputObject @($ui.messages)
    Show-Bubble -Text $message
}

function Keep-OnScreen {
    $work = [Windows.SystemParameters]::WorkArea
    if ($window.Left -lt $work.Left) { $window.Left = $work.Left }
    if ($window.Top -lt $work.Top) { $window.Top = $work.Top }
    if (($window.Left + $window.Width) -gt $work.Right) {
        $window.Left = [Math]::Max($work.Left, $work.Right - $window.Width)
    }
    if (($window.Top + $window.Height) -gt $work.Bottom) {
        $window.Top = [Math]::Max($work.Top, $work.Bottom - $window.Height)
    }
}

function Bring-JerryHome {
    $work = [Windows.SystemParameters]::WorkArea
    $window.Left = $work.Right - $window.Width - 22
    $window.Top = $work.Bottom - $window.Height - 8
    if ($window.IsVisible) {
        $window.Activate()
        Show-Bubble -Text $ui.homeMessage
    }
}

function Set-PetScale {
    param([double]$NewScale)
    $script:scale = [Math]::Max(0.72, [Math]::Min(1.35, $NewScale))
    $window.Width = 280 * $script:scale
    $window.Height = 390 * $script:scale
    $petSurface.LayoutTransform = New-Object Windows.Media.ScaleTransform($script:scale, $script:scale)
    $bubble.Width = [Math]::Max(180, 256 * $script:scale)
    Keep-OnScreen
}

function Set-PetPose {
    param([string]$Pose)
    if (-not $petBitmaps.ContainsKey($Pose)) { $Pose = 'Default' }
    $script:currentPose = $Pose
    $petImage.Source = $petBitmaps[$Pose]
    if ($Pose -eq 'Default') {
        $eyeLayer.Visibility = [Windows.Visibility]::Visible
    } else {
        $eyeLayer.Visibility = [Windows.Visibility]::Collapsed
    }
}

function Finish-PetAction {
    Set-PetPose -Pose 'Default'
    $script:actionName = $null
    $script:actionStarted = [DateTime]::MinValue
    $script:actionDuration = 0.0
    $bobTransform.X = 0
    $bobTransform.Y = 0
    $rotateTransform.Angle = 0
    $flipTransform.ScaleY = 1
    $script:roaming = $script:resumeRoaming
    $script:nextActionAt = [DateTime]::Now.AddSeconds((Get-Random -Minimum 12 -Maximum 27))
}

function Start-PetAction {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [switch]$Silent
    )

    if ($null -eq $script:actionName) {
        $script:resumeRoaming = $script:roaming
    }
    $script:roaming = $false
    $script:actionName = $Name
    $script:actionStarted = [DateTime]::Now

    switch ($Name) {
        'Bow' { $script:actionDuration = 2.2; Set-PetPose -Pose 'Bow' }
        'CurtainBow' { $script:actionDuration = 2.6; Set-PetPose -Pose 'CurtainBow' }
        'Wave' { $script:actionDuration = 2.3; Set-PetPose -Pose 'Wave' }
        'Celebrate' { $script:actionDuration = 2.4; Set-PetPose -Pose 'Celebrate' }
        'Hop' { $script:actionDuration = 1.7; Set-PetPose -Pose 'Default' }
        'Dance' { $script:actionDuration = 2.7; Set-PetPose -Pose 'Default' }
        'TipHat' { $script:actionDuration = 1.5; Set-PetPose -Pose 'Default' }
        'Wiggle' { $script:actionDuration = 1.8; Set-PetPose -Pose 'Default' }
        default { Finish-PetAction; return }
    }

    if (-not $Silent) {
        Show-Bubble -Text $ui.actionMessages.$Name -Seconds 3.8
    }
}

function Start-RandomPetAction {
    param([switch]$Silent)
    $action = Get-Random -InputObject @('Bow', 'CurtainBow', 'Wave', 'Celebrate', 'Hop', 'Dance', 'TipHat', 'Wiggle')
    Start-PetAction -Name $action -Silent:$Silent
}

function Update-EyeRig {
    param([DateTime]$Now)

    if ($script:currentPose -ne 'Default') { return }
    if ($Now -lt $script:blinkEnd) {
        $eyeRig.Visibility = [Windows.Visibility]::Collapsed
        $blinkLid.Visibility = [Windows.Visibility]::Visible
        return
    }

    if ($Now -ge $script:nextBlinkAt) {
        $script:blinkEnd = $Now.AddMilliseconds(145)
        $script:nextBlinkAt = $Now.AddMilliseconds((Get-Random -Minimum 1800 -Maximum 5200))
        $eyeRig.Visibility = [Windows.Visibility]::Collapsed
        $blinkLid.Visibility = [Windows.Visibility]::Visible
        return
    }

    $eyeRig.Visibility = [Windows.Visibility]::Visible
    $blinkLid.Visibility = [Windows.Visibility]::Collapsed
    $cursor = [System.Windows.Forms.Cursor]::Position
    $surfaceWidth = 265 * $script:scale
    $surfaceHeight = 330 * $script:scale
    $surfaceLeft = ($window.Width - $surfaceWidth) / 2.0
    $surfaceTop = $window.Height - $surfaceHeight
    $eyeLogicalX = 181.0
    if ($script:direction -lt 0) { $eyeLogicalX = 265.0 - $eyeLogicalX }
    $eyeScreenX = $window.Left + $surfaceLeft + ($eyeLogicalX * $script:scale)
    $eyeScreenY = $window.Top + $surfaceTop + (90 * $script:scale)
    $screenDx = $cursor.X - $eyeScreenX
    $screenDy = $cursor.Y - $eyeScreenY
    $localDx = $screenDx * $script:direction
    $moveX = [Math]::Max(-2.1, [Math]::Min(2.1, $localDx / 95.0))
    $moveY = [Math]::Max(-2.0, [Math]::Min(2.0, $screenDy / 95.0))
    $eyePupilTransform.X = $moveX
    $eyePupilTransform.Y = $moveY
    $eyeGlintTransform.X = $moveX * 0.65
    $eyeGlintTransform.Y = $moveY * 0.65
}

$focusTimer = New-Object Windows.Threading.DispatcherTimer
$focusTimer.Interval = [TimeSpan]::FromSeconds(1)

function Cancel-FocusTimer {
    $focusTimer.Stop()
    $script:focusEnd = $null
    $script:focusLabel = ''
    $statusPill.Visibility = [Windows.Visibility]::Collapsed
}

function Start-FocusTimer {
    param(
        [int]$Minutes,
        [string]$Label,
        [string]$Message
    )
    $script:focusEnd = [DateTime]::Now.AddMinutes($Minutes)
    $script:focusLabel = $Label
    $script:roaming = $false
    if ($null -ne $script:roamMenuItem) { $script:roamMenuItem.IsChecked = $false }
    $statusPill.Visibility = [Windows.Visibility]::Visible
    $focusTimer.Start()
    Show-Bubble -Text $Message -Seconds 5
}

$focusTimer.Add_Tick({
    if ($null -eq $script:focusEnd) { return }
    $remaining = $script:focusEnd - [DateTime]::Now
    if ($remaining.TotalSeconds -le 0) {
        $finishedLabel = $script:focusLabel
        Cancel-FocusTimer
        [System.Media.SystemSounds]::Asterisk.Play()
        if ($finishedLabel -eq $ui.focusLabel) {
            Show-Bubble -Text $ui.focusDone -Seconds 8
        } else {
            Show-Bubble -Text $ui.breakDone -Seconds 8
        }
        $notifyIcon.BalloonTipTitle = $ui.title
        $notifyIcon.BalloonTipText = $ui.timerDoneTray
        $notifyIcon.ShowBalloonTip(4000)
        return
    }
    $statusText.Text = $script:focusLabel + ' ' + $remaining.ToString('mm\:ss')
})

$idleTimer = New-Object Windows.Threading.DispatcherTimer
$idleTimer.Interval = [TimeSpan]::FromMilliseconds(40)
$idleTimer.Add_Tick({
    $script:phase += 0.12
    $now = [DateTime]::Now
    $flipTransform.ScaleX = $script:direction

    if ($null -ne $script:actionName) {
        $elapsed = ($now - $script:actionStarted).TotalSeconds
        $progress = [Math]::Min(1.0, $elapsed / $script:actionDuration)
        switch ($script:actionName) {
            'Bow' {
                $bobTransform.Y = [Math]::Sin($progress * [Math]::PI) * 5
                $rotateTransform.Angle = [Math]::Sin($progress * [Math]::PI) * -2
            }
            'CurtainBow' {
                $bobTransform.Y = [Math]::Sin($progress * [Math]::PI) * 7
                $rotateTransform.Angle = [Math]::Sin($progress * [Math]::PI) * -3
            }
            'Wave' {
                $bobTransform.Y = [Math]::Sin($elapsed * 7) * 2
                $rotateTransform.Angle = [Math]::Sin($elapsed * 10) * 2.4
            }
            'Celebrate' {
                $bobTransform.Y = -[Math]::Abs([Math]::Sin($progress * [Math]::PI * 3)) * 30
                $rotateTransform.Angle = [Math]::Sin($progress * [Math]::PI * 6) * 3
            }
            'Hop' {
                $bobTransform.Y = -[Math]::Abs([Math]::Sin($progress * [Math]::PI * 4)) * 34
                $rotateTransform.Angle = [Math]::Sin($progress * [Math]::PI * 4) * 2
            }
            'Dance' {
                $bobTransform.X = [Math]::Sin($elapsed * 10) * 9
                $bobTransform.Y = -[Math]::Abs([Math]::Sin($elapsed * 10)) * 7
                $rotateTransform.Angle = [Math]::Sin($elapsed * 10) * 7
            }
            'TipHat' {
                $rotateTransform.Angle = -[Math]::Sin($progress * [Math]::PI) * 10
                $bobTransform.Y = [Math]::Sin($progress * [Math]::PI) * 4
            }
            'Wiggle' {
                $rotateTransform.Angle = [Math]::Sin($elapsed * 18) * 6
                $flipTransform.ScaleY = 1.0 + ([Math]::Sin($elapsed * 18) * 0.018)
            }
        }
        if ($elapsed -ge $script:actionDuration) { Finish-PetAction }
    } else {
        $bobTransform.X = 0
        $bobTransform.Y = [Math]::Sin($script:phase) * 2.4
        $rotateTransform.Angle = [Math]::Sin($script:phase * 0.58) * 1.25
        $flipTransform.ScaleY = 1.0 + ([Math]::Sin($script:phase * 0.72) * 0.004)
    }

    Update-EyeRig -Now $now

    if ($script:roaming) {
        $work = [Windows.SystemParameters]::WorkArea
        $next = $window.Left + ($script:direction * 0.72)
        if ($next -le $work.Left) {
            $script:direction = 1.0
            $next = $work.Left
        } elseif (($next + $window.Width) -ge $work.Right) {
            $script:direction = -1.0
            $next = $work.Right - $window.Width
        }
        $window.Left = $next
    }

    if ($script:autoActions -and $null -eq $script:actionName -and $null -eq $script:focusEnd -and $now -ge $script:nextActionAt) {
        Start-RandomPetAction -Silent
    }
})
$idleTimer.Start()

$contextMenu = New-Object Windows.Controls.ContextMenu
$contextMenu.Background = [Windows.Media.Brushes]::White
$contextMenu.Padding = '4'

function Add-PetMenuItem {
    param(
        [string]$Header,
        [scriptblock]$OnClick,
        [switch]$Checkable
    )
    $item = New-Object Windows.Controls.MenuItem
    $item.Header = $Header
    $item.Padding = '10,6'
    $item.IsCheckable = $Checkable.IsPresent
    $item.Add_Click($OnClick)
    [void]$contextMenu.Items.Add($item)
    return $item
}

function Add-PetSeparator {
    [void]$contextMenu.Items.Add((New-Object Windows.Controls.Separator))
}

function Add-PetSubMenu {
    param([string]$Header)
    $menu = New-Object Windows.Controls.MenuItem
    $menu.Header = $Header
    $menu.Padding = '10,6'
    [void]$contextMenu.Items.Add($menu)
    return $menu
}

function Add-PetChildMenuItem {
    param(
        [Windows.Controls.MenuItem]$Parent,
        [string]$Header,
        [scriptblock]$OnClick,
        [switch]$Checkable
    )
    $item = New-Object Windows.Controls.MenuItem
    $item.Header = $Header
    $item.Padding = '10,6'
    $item.IsCheckable = $Checkable.IsPresent
    $item.Add_Click($OnClick)
    [void]$Parent.Items.Add($item)
    return $item
}

$actionsMenu = Add-PetSubMenu -Header $ui.menu.actions
$randomActionItem = Add-PetChildMenuItem -Parent $actionsMenu -Header $ui.actions.random -OnClick { Start-RandomPetAction }
$bowActionItem = Add-PetChildMenuItem -Parent $actionsMenu -Header $ui.actions.bow -OnClick { Start-PetAction -Name 'Bow' }
$curtainBowActionItem = Add-PetChildMenuItem -Parent $actionsMenu -Header $ui.actions.curtainBow -OnClick { Start-PetAction -Name 'CurtainBow' }
$waveActionItem = Add-PetChildMenuItem -Parent $actionsMenu -Header $ui.actions.wave -OnClick { Start-PetAction -Name 'Wave' }
$celebrateActionItem = Add-PetChildMenuItem -Parent $actionsMenu -Header $ui.actions.celebrate -OnClick { Start-PetAction -Name 'Celebrate' }
$hopActionItem = Add-PetChildMenuItem -Parent $actionsMenu -Header $ui.actions.hop -OnClick { Start-PetAction -Name 'Hop' }
$danceActionItem = Add-PetChildMenuItem -Parent $actionsMenu -Header $ui.actions.dance -OnClick { Start-PetAction -Name 'Dance' }
$tipHatActionItem = Add-PetChildMenuItem -Parent $actionsMenu -Header $ui.actions.tipHat -OnClick { Start-PetAction -Name 'TipHat' }
$wiggleActionItem = Add-PetChildMenuItem -Parent $actionsMenu -Header $ui.actions.wiggle -OnClick { Start-PetAction -Name 'Wiggle' }
[void]$actionsMenu.Items.Add((New-Object Windows.Controls.Separator))
$autoActionItem = Add-PetChildMenuItem -Parent $actionsMenu -Header $ui.actions.auto -Checkable -OnClick {
    $script:autoActions = $autoActionItem.IsChecked
    $script:nextActionAt = [DateTime]::Now.AddSeconds((Get-Random -Minimum 8 -Maximum 18))
    if ($script:autoActions) {
        Show-Bubble -Text $ui.autoActionsOn
    } else {
        Show-Bubble -Text $ui.autoActionsOff
    }
}
$autoActionItem.IsChecked = $true

$sizeMenu = Add-PetSubMenu -Header $ui.menu.size
$smallSizeItem = Add-PetChildMenuItem -Parent $sizeMenu -Header $ui.sizes.small -OnClick { Set-PetScale 0.72 }
$normalSizeItem = Add-PetChildMenuItem -Parent $sizeMenu -Header $ui.sizes.normal -OnClick { Set-PetScale 1.0 }
$largeSizeItem = Add-PetChildMenuItem -Parent $sizeMenu -Header $ui.sizes.large -OnClick { Set-PetScale 1.18 }
$extraLargeSizeItem = Add-PetChildMenuItem -Parent $sizeMenu -Header $ui.sizes.extraLarge -OnClick { Set-PetScale 1.35 }

Add-PetSeparator

$askItem = Add-PetMenuItem -Header $ui.menu.ask -OnClick {
    $question = [Microsoft.VisualBasic.Interaction]::InputBox($ui.askPrompt, $ui.askTitle, '')
    if (-not [string]::IsNullOrWhiteSpace($question)) {
        [Windows.Clipboard]::SetText($question.Trim())
        Show-Bubble -Text $ui.copiedMessage -Seconds 6
    }
}

$tipItem = Add-PetMenuItem -Header $ui.menu.tip -OnClick {
    Show-Bubble -Text (Get-Random -InputObject @($ui.tips)) -Seconds 7
}

$webItem = Add-PetMenuItem -Header $ui.menu.openCodex -OnClick {
    Start-Process 'https://chatgpt.com/codex'
    Show-Bubble -Text $ui.openedCodex
}

Add-PetSeparator

$focusItem = Add-PetMenuItem -Header $ui.menu.focus -OnClick {
    Start-FocusTimer -Minutes 25 -Label $ui.focusLabel -Message $ui.focusStart
}

$breakItem = Add-PetMenuItem -Header $ui.menu.break -OnClick {
    Start-FocusTimer -Minutes 5 -Label $ui.breakLabel -Message $ui.breakStart
}

$cancelTimerItem = Add-PetMenuItem -Header $ui.menu.cancelTimer -OnClick {
    if ($null -ne $script:focusEnd) {
        Cancel-FocusTimer
        Show-Bubble -Text $ui.timerCancelled
    }
}

Add-PetSeparator

$script:roamMenuItem = Add-PetMenuItem -Header $ui.menu.roam -Checkable -OnClick {
    $script:roaming = $script:roamMenuItem.IsChecked
    if ($script:roaming) {
        $window.Top = [Windows.SystemParameters]::WorkArea.Bottom - $window.Height - 8
        Show-Bubble -Text $ui.roamOn
    } else {
        Show-Bubble -Text $ui.roamOff
    }
}

$topItem = Add-PetMenuItem -Header $ui.menu.topmost -Checkable -OnClick {
    $window.Topmost = $topItem.IsChecked
}
$topItem.IsChecked = $true

$homeItem = Add-PetMenuItem -Header $ui.menu.home -OnClick { Bring-JerryHome }

Add-PetSeparator

$exitItem = Add-PetMenuItem -Header $ui.menu.exit -OnClick { $window.Close() }
$petSurface.ContextMenu = $contextMenu

$petSurface.Add_MouseEnter({ $hintPill.Opacity = 1.0 })
$petSurface.Add_MouseLeave({ $hintPill.Opacity = 0.0 })
$petSurface.Add_MouseWheel({
    param($sender, $eventArgs)
    if ($eventArgs.Delta -gt 0) {
        Set-PetScale ($script:scale + 0.08)
    } else {
        Set-PetScale ($script:scale - 0.08)
    }
    $eventArgs.Handled = $true
})

$petSurface.Add_MouseLeftButtonDown({
    param($sender, $eventArgs)
    if ($eventArgs.ClickCount -ge 2) {
        Show-RandomMessage
        Start-RandomPetAction
        $eventArgs.Handled = $true
        return
    }
    try {
        $window.DragMove()
        Keep-OnScreen
    } catch {
        # DragMove can throw if the button is released before the call reaches WPF.
    }
})

$notifyIcon = New-Object System.Windows.Forms.NotifyIcon
$notifyIcon.Icon = [System.Drawing.SystemIcons]::Information
$notifyIcon.Text = 'Codex Jerry Pet'
$notifyIcon.Visible = $true

$trayMenu = New-Object System.Windows.Forms.ContextMenuStrip
$trayHome = $trayMenu.Items.Add($ui.tray.home)
$trayExit = $trayMenu.Items.Add($ui.tray.exit)
$trayHome.Add_Click({ Bring-JerryHome })
$trayExit.Add_Click({ $window.Close() })
$notifyIcon.ContextMenuStrip = $trayMenu
$notifyIcon.Add_DoubleClick({ Bring-JerryHome })

$window.Add_SourceInitialized({
    Bring-JerryHome
    Show-Bubble -Text $ui.welcome -Seconds 7
})

$smokeTimer = $null
if ($SmokeTest) {
    $smokeActions = @('Bow', 'CurtainBow', 'Wave', 'Celebrate', 'Hop', 'Dance', 'TipHat', 'Wiggle')
    $smokeScales = @(0.72, 1.0, 1.18, 1.35)
    $script:smokeIndex = 0
    $smokeTimer = New-Object Windows.Threading.DispatcherTimer
    $smokeTimer.Interval = [TimeSpan]::FromMilliseconds(220)
    $smokeTimer.Add_Tick({
        if ($script:smokeIndex -ge $smokeActions.Count) {
            $smokeTimer.Stop()
            Set-PetScale 1.0
            $window.Close()
            return
        }
        Set-PetScale $smokeScales[$script:smokeIndex % $smokeScales.Count]
        Start-PetAction -Name $smokeActions[$script:smokeIndex] -Silent
        $script:actionDuration = 0.16
        $script:smokeIndex++
    })
    $window.Add_ContentRendered({ $smokeTimer.Start() })
}

$window.Add_Closed({
    if ($script:closing) { return }
    $script:closing = $true
    $idleTimer.Stop()
    $focusTimer.Stop()
    $bubbleTimer.Stop()
    $notifyIcon.Visible = $false
    $notifyIcon.Dispose()
    $trayMenu.Dispose()
    if ($null -ne $mutex) {
        try { $mutex.ReleaseMutex() } catch { }
        $mutex.Dispose()
    }
})

[void]$window.ShowDialog()
if ($SmokeTest) { 'SmokeTest: OK' }
