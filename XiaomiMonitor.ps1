Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms.DataVisualization

$ErrorActionPreference = 'Stop'

# Windows Core Audio - leitura de volume
$audioCode = @'
using System;
using System.Runtime.InteropServices;

[ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")]
class MMDeviceEnumerator {}

[ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"),
InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IDeviceEnumerator {
    void EnumAudioEndpoints(int flow, int mask, out IntPtr devices);
    void GetDefaultAudioEndpoint(int flow, int role, out IDevice device);
    void GetDevice([MarshalAs(UnmanagedType.LPWStr)] string id, out IDevice device);
}

[ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"),
InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IDevice {
    void Activate(ref Guid iid, int context, IntPtr parameters,
        [MarshalAs(UnmanagedType.IUnknown)] out object result);
}

[ComImport, Guid("5CDF2C82-841E-4546-9722-0CF74078229A"),
InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IEndpointVolume {
    void RegisterControlChangeNotify(IntPtr p);
    void UnregisterControlChangeNotify(IntPtr p);
    void GetChannelCount(out uint count);
    void SetMasterVolumeLevel(float level, Guid context);
    void SetMasterVolumeLevelScalar(float level, Guid context);
    void GetMasterVolumeLevel(out float level);
    void GetMasterVolumeLevelScalar(out float level);
}

[ComImport, Guid("1CB9AD4C-DBFA-4c32-B178-C2F568A703B2"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IAudioClient {
    void Initialize(int mode, uint flags, long duration, long periodicity, IntPtr format, IntPtr session);
    void GetBufferSize(out uint frames);
    void GetStreamLatency(out long latency);
    void GetCurrentPadding(out uint frames);
    void IsFormatSupported(int mode, IntPtr format, out IntPtr closest);
    void GetMixFormat(out IntPtr format);
}
public class XiaomiAudio {
    public static string GetFormat(string id) {
        IDeviceEnumerator e = null; IDevice d = null; object obj = null; IntPtr ptr = IntPtr.Zero;
        try {
            e = (IDeviceEnumerator)new MMDeviceEnumerator();
            e.GetDevice(id, out d);
            Guid g = typeof(IAudioClient).GUID;
            d.Activate(ref g, 23, IntPtr.Zero, out obj);
            ((IAudioClient)obj).GetMixFormat(out ptr);
            return String.Format("{0} canais | {1} Hz | {2} bits", Marshal.ReadInt16(ptr,2), Marshal.ReadInt32(ptr,4), Marshal.ReadInt16(ptr,14));
        } finally {
            if(ptr != IntPtr.Zero) Marshal.FreeCoTaskMem(ptr);
            if(obj != null) Marshal.ReleaseComObject(obj);
            if(d != null) Marshal.ReleaseComObject(d);
            if(e != null) Marshal.ReleaseComObject(e);
        }
    }
    public static int GetVolume(string id) {
        IDeviceEnumerator e = null;
        IDevice d = null;
        object obj = null;
        try {
            e = (IDeviceEnumerator)new MMDeviceEnumerator();
            e.GetDevice(id, out d);
            Guid g = typeof(IEndpointVolume).GUID;
            d.Activate(ref g, 23, IntPtr.Zero, out obj);
            float value;
            ((IEndpointVolume)obj).GetMasterVolumeLevelScalar(out value);
            return (int)Math.Round(value * 100);
        } finally {
            if(obj != null) Marshal.ReleaseComObject(obj);
            if(d != null) Marshal.ReleaseComObject(d);
            if(e != null) Marshal.ReleaseComObject(e);
        }
    }
}
'@

$audioReady = $false
try {
    Add-Type -TypeDefinition $audioCode
    $audioReady = $true
} catch {}

$script:log = @()
$appDir = $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($appDir)) {
 $appDir = [IO.Path]::GetDirectoryName([Diagnostics.Process]::GetCurrentProcess().MainModule.FileName)
}
$script:historyPath = Join-Path $appDir 'bateria.csv'
$script:samples = @()
$script:session = [guid]::NewGuid().ToString()
$script:lastSample = [datetime]::MinValue
$script:alerted = $false
Add-Type -ReferencedAssemblies System.Windows.Forms,System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;
public class Surface6 : Panel {
 public Surface6(){DoubleBuffered=true;}
 protected override void OnSizeChanged(EventArgs e){
  base.OnSizeChanged(e);
  if(Width<24||Height<24)return;
  using(var path=new GraphicsPath()){
   path.AddArc(0,0,24,24,180,90); path.AddArc(Width-24,0,24,24,270,90);
   path.AddArc(Width-24,Height-24,24,24,0,90); path.AddArc(0,Height-24,24,24,90,90);
   path.CloseFigure(); Region=new Region(path);
  }
 }
}
public class Dial6 : Control {
 public int Level=-1;
 public Dial6(){DoubleBuffered=true;}
 protected override void OnPaint(PaintEventArgs e){
  var g=e.Graphics; g.SmoothingMode=SmoothingMode.AntiAlias;
  var r=new Rectangle(9,9,Width-18,Height-18);
  using(var pen=new Pen(Color.FromArgb(55,69,79),11)){
   g.DrawEllipse(pen,r);
   pen.Color=ForeColor;pen.StartCap=pen.EndCap=LineCap.Round;
   if(Level>0)g.DrawArc(pen,r,-90f,3.6f*Level);
  }
  TextRenderer.DrawText(g,Text,Font,ClientRectangle,ForeColor,TextFormatFlags.HorizontalCenter|TextFormatFlags.VerticalCenter);
 }
}
'@
[Windows.Forms.Application]::EnableVisualStyles()
$bg=[Drawing.ColorTranslator]::FromHtml('#10161e')
$card=[Drawing.ColorTranslator]::FromHtml('#1d2834')
$fg=[Drawing.Color]::WhiteSmoke
$muted=[Drawing.ColorTranslator]::FromHtml('#adbdce')
$accent=[Drawing.ColorTranslator]::FromHtml('#50e3b5')
$form=New-Object Windows.Forms.Form
$form.Text='Xiaomi Sound Outdoor Monitor   •   1.1'
$form.StartPosition='CenterScreen'
$form.FormBorderStyle='FixedSingle'
$form.MaximizeBox=$false
$form.AutoScaleMode='None'
$form.ClientSize=[Drawing.Size]::new(980,630)
$form.BackColor=$bg
$form.ForeColor=$fg
function Place6($parent,$kind,$x,$y,$w,$h,$caption='',$size=10){
 $u=New-Object $kind
 $u.SetBounds($x,$y,$w,$h)
 $u.Font=[Drawing.Font]::new('Segoe UI',$size,[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Point)
 $u.Text=$caption
 $u.ForeColor=$fg
 if($u -is [Windows.Forms.Label]){$u.TextAlign='MiddleLeft';$u.AutoEllipsis=$true}
 if($u -is [Windows.Forms.Button]){
  $u.FlatStyle='Flat';$u.FlatAppearance.BorderSize=0;$u.BackColor=$card
  $u.FlatAppearance.MouseOverBackColor=[Drawing.Color]::DarkSlateGray
  $u.Cursor='Hand'
 }
 if($kind -eq 'Surface6'){$u.BackColor=$card}
 $parent.Controls.Add($u)
 return $u
}
function Label6($parent,$x,$y,$w,$h,$title,$size=10,$color=$muted){
 $l=Place6 $parent Windows.Forms.Label $x $y $w $h $title $size
 $l.ForeColor=$color
 return $l
}
$rail=Place6 $form Windows.Forms.Panel 0 0 182 630
$rail.BackColor=[Drawing.Color]::FromArgb(22,31,42)
$null=Label6 $rail 20 16 155 34 'Sound Outdoor' 15 $fg
$null=Label6 $rail 22 48 145 22 'MONITOR    /    1.1' 9 $accent
$pages=@()
$buttons=@()
function Show-Page6([int]$index){
 for($k=0;$k -lt $pages.Count;$k++){
  $on=$k -eq $index
  $pages[$k].Visible=$on
  $buttons[$k].BackColor=if($on){[Drawing.Color]::FromArgb(30,67,66)}else{$rail.BackColor}
  $buttons[$k].ForeColor=if($on){$accent}else{$muted}
 }
 $heading.Text=$buttons[$index].Text.Trim()
}
foreach($title in 'Monitor','Áudio','Hardware','Histórico','Diagnóstico','Ajustes'){
 $i=$pages.Count
 $btn=Place6 $rail Windows.Forms.Button 10 (100+50*$i) 162 44 "   $title" 11
 $btn.TextAlign='MiddleLeft';$btn.Tag=$i
 $btn.Add_Click({Show-Page6 $this.Tag})
 $buttons+=$btn
 $page=Place6 $form Windows.Forms.Panel 204 81 754 530
 $page.Visible=$false
 $pages+=$page
}
$heading=Label6 $form 205 14 235 52 'Monitor' 21 $fg
$refresh=Place6 $form Windows.Forms.Button 724 23 112 36 'Atualizar'
$export=Place6 $form Windows.Forms.Button 846 23 112 36 'Exportar'
$auto=Place6 $form Windows.Forms.CheckBox 535 23 182 36 'Automático'
$auto.Checked=$true
$null=Label6 $rail 21 530 150 24 'ÚLTIMA CONSULTA' 9
$readLabel=Label6 $rail 20 553 150 42 '—' 16 $fg
$monitor=$pages[0]
$hero=Place6 $monitor Surface6 0 0 754 190
$batteryLabel=Place6 $hero Dial6 24 15 160 160 '—' 25
$null=Label6 $hero 210 20 510 37 'Xiaomi Sound Outdoor' 19 $fg
$statusLabel=Label6 $hero 212 63 500 28 'Procurando dispositivo…' 12 $accent
$null=Label6 $hero 212 110 260 22 'AUTONOMIA ESTIMADA' 9
$estimateLabel=Label6 $hero 212 134 290 36 'Coletando dados' 15 $fg
$null=Label6 $hero 530 110 200 22 'DESCONEXÕES' 9
$lossLabel=Label6 $hero 530 134 180 36 '0' 15 $fg
function Metric6($x,$w,$title,$size){
 $p=Place6 $monitor Surface6 $x 204 $w 90
 $null=Label6 $p 14 9 ($w-22) 24 $title 9
 return Label6 $p 14 34 ($w-20) 45 '—' $size $fg
}
$volumeLabel=Metric6 0 156 'VOLUME WINDOWS' 19
$formatLabel=Metric6 168 314 'MIXAGEM DO WINDOWS' 12
$modeLabel=Metric6 494 260 'PERFIS DETECTADOS' 12
$graphCard=Place6 $monitor Surface6 0 308 754 222
$null=Label6 $graphCard 18 7 500 28 'Histórico de carga' 12 $fg
$graph=Place6 $graphCard Windows.Forms.Panel 10 40 734 176
function Text6($page,$y){
 $t=Place6 $page Windows.Forms.TextBox 0 $y 754 (530-$y)
 $t.Multiline=$true;$t.Height=530-$y;$t.ReadOnly=$true;$t.WordWrap=$false
 $t.ScrollBars='Both';$t.BorderStyle='None';$t.BackColor=$card
 return $t
}
$audioBox=Text6 $pages[1] 0
$hardwareBox=Text6 $pages[2] 0
$historyBox=Text6 $pages[3] 0
$diagnose=Place6 $pages[4] Windows.Forms.Button 0 0 210 38 'Coletar diagnóstico'
$debugBox=Text6 $pages[4] 52
$debugBox.Text='Clique em Coletar diagnóstico para consultar as propriedades Bluetooth.'
$settings=Place6 $pages[5] Surface6 0 0 754 362
$null=Label6 $settings 24 18 515 35 'Preferências deste computador' 15 $fg
$null=Label6 $settings 24 78 390 32 'Intervalo entre consultas (segundos)' 11
$null=Label6 $settings 24 131 390 32 'Avisar quando a carga atingir (%)' 11
$delay=Place6 $settings Windows.Forms.NumericUpDown 440 80 100 34
$limit=Place6 $settings Windows.Forms.NumericUpDown 440 133 100 34
foreach($n in $delay,$limit){$n.BackColor=$bg;$n.Minimum=1;$n.Maximum=60}
$delay.Minimum=2;$delay.Value=5;$limit.Value=20
$mini=Place6 $settings Windows.Forms.CheckBox 24 180 550 36 'Abrir minimizado na bandeja'
$save=Place6 $settings Windows.Forms.Button 24 248 180 39 'Salvar ajustes'
$saved=Label6 $settings 216 246 520 50 '' 10 $accent
$cfg=Join-Path $appDir 'ajustes.json'
try{
 if(Test-Path -LiteralPath $cfg){
  $prefs=Get-Content -Raw -LiteralPath $cfg | ConvertFrom-Json
  $delay.Value=$prefs.intervalo;$limit.Value=$prefs.alerta;$mini.Checked=$prefs.minimizado
 }
}catch{$saved.Text='Confira os ajustes e salve novamente.'}
$script:seconds=[int]$delay.Value
$script:threshold=[int]$limit.Value
$save.Add_Click({
 try{
  @{intervalo=[int]$delay.Value;alerta=[int]$limit.Value;minimizado=$mini.Checked} | ConvertTo-Json | Set-Content -LiteralPath $cfg -Encoding UTF8
  $script:seconds=[int]$delay.Value;$script:threshold=[int]$limit.Value
  $script:nextScan=[datetime]::Now
  $saved.Text='Ajustes salvos.'
 }catch{$saved.Text=$_.Exception.Message}
})
Show-Page6 0
$chart = New-Object Windows.Forms.DataVisualization.Charting.Chart
$chart.Dock = 'Fill'
$chart.BackColor = $card
$area = New-Object Windows.Forms.DataVisualization.Charting.ChartArea('Carga')
$area.BackColor = $card
$area.AxisY.Minimum = 0
$area.AxisY.Maximum = 100
$area.AxisY.Title = 'Bateria (%)'
$area.AxisX.LabelStyle.Format = 'dd/MM HH:mm'
foreach($axis in @($area.AxisX,$area.AxisY)){
 $axis.LabelStyle.ForeColor=$fg; $axis.TitleForeColor=$fg
 $axis.MajorGrid.LineColor=[Drawing.Color]::DimGray
}
$chart.ChartAreas.Add($area)
$series = New-Object Windows.Forms.DataVisualization.Charting.Series('Bateria')
$series.ChartType = 'StepLine'
$series.MarkerSize = 4
$series.MarkerStyle='Circle'
$series.BorderWidth=2
$series.Color = $accent
$series.XValueType = 'DateTime'
$chart.Series.Add($series)
$graph.Controls.Add($chart)
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class XiaomiTrayNative {
 [DllImport("user32.dll")] public static extern bool DestroyIcon(IntPtr h);
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int command);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
}
'@
# Keep the proper application icon on the actual WinForms window.
$script:windowIcon = $null
try {
 $launcherPath = Join-Path $appDir 'XiaomiMonitor-GUI.exe'
 if (Test-Path -LiteralPath $launcherPath) {
  $script:windowIcon = [Drawing.Icon]::ExtractAssociatedIcon($launcherPath)
  if ($script:windowIcon) { $form.Icon = $script:windowIcon }
 }
} catch { }
$script:restoringWindow = $false
function Restore-MonitorWindow {
 if ($form.IsDisposed -or $script:restoringWindow) { return }
 $script:restoringWindow = $true
 try {
  # Show() can emit Resize while the old state is still Minimized.
  # The restoring guard prevents that event from hiding the form again.
  $form.Show()
  $form.WindowState = [Windows.Forms.FormWindowState]::Normal
  [void][XiaomiTrayNative]::ShowWindow($form.Handle, 9)
  $form.BringToFront()
  $form.Activate()
  [void][XiaomiTrayNative]::SetForegroundWindow($form.Handle)
 } catch {
  [void][Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Xiaomi Monitor')
 } finally {
  $script:restoringWindow = $false
 }
}
$tray = New-Object Windows.Forms.NotifyIcon
$tray.Icon = [Drawing.SystemIcons]::Information
$tray.Text = 'Xiaomi Monitor'
$tray.Visible = $true
$tray.Add_DoubleClick({Restore-MonitorWindow})
$menu = New-Object Windows.Forms.ContextMenuStrip
$openItem = $menu.Items.Add('Abrir monitor')
$openItem.Add_Click({Restore-MonitorWindow})
$exitItem = $menu.Items.Add('Sair')
$exitItem.Add_Click({$form.Close()})
$tray.ContextMenuStrip = $menu
$form.Add_Resize({ if (!$script:restoringWindow -and $form.WindowState -eq [Windows.Forms.FormWindowState]::Minimized) { $form.Hide() } })
function Reset-Tray {
 $old = $tray.Icon
 $tray.Icon = [Drawing.SystemIcons]::Information
 if($script:ownedIcon){$old.Dispose();$script:ownedIcon=$false}
}
function Update-Graph {
 $series.Points.Clear()
 foreach($p in $script:samples){
  try{[void]$series.Points.AddXY(([datetime]::Parse($p.Time,[Globalization.CultureInfo]::InvariantCulture)).ToOADate(),[int]$p.Battery)}catch{}
 }
}
try {
 if(Test-Path $script:historyPath){$script:samples=@(Import-Csv $script:historyPath | Select-Object -Last 2000)}
 Update-Graph
}catch{}
function Record-Battery([int]$b){
 $now=[datetime]::Now
 if(($now-$script:lastSample).TotalSeconds -gt 150){$script:session=[guid]::NewGuid().ToString()}
 if(($now-$script:lastSample).TotalSeconds -ge 60 -or $script:lastBattery -ne $b){
  $p=[pscustomobject]@{Time=$now.ToString('o');Battery=$b;Session=$script:session}
  try{$p | Export-Csv -Path $script:historyPath -Append -NoTypeInformation -Encoding UTF8}catch{Add-Log 'Falha ao salvar historico de bateria'}
  $script:samples=@(($script:samples+@($p)) | Select-Object -Last 2000)
  $script:lastSample=$now
  Update-Graph
 }
 if(!$script:ownedIcon -or $script:lastBattery -ne $b){
 $tray.Text="Xiaomi Sound Outdoor - $b%"
 try {
  $bmp=New-Object Drawing.Bitmap(32,32)
  $g=[Drawing.Graphics]::FromImage($bmp)
  $font=New-Object Drawing.Font('Segoe UI',12,[Drawing.FontStyle]::Bold,[Drawing.GraphicsUnit]::Pixel)
  $g.Clear($bg)
  $g.DrawString("$b",$font,[Drawing.Brushes]::White,1,7)
  $handle=$bmp.GetHicon()
  $ico=[Drawing.Icon]::FromHandle($handle)
  $newIcon=$ico.Clone()
  $old=$tray.Icon
  $tray.Icon=$newIcon
  if($script:ownedIcon){$old.Dispose()}
  $script:ownedIcon=$true
  $ico.Dispose()
  [void][XiaomiTrayNative]::DestroyIcon($handle)
  $font.Dispose();$g.Dispose();$bmp.Dispose()
 }catch{}
 }
 if($b -le $script:threshold -and !$script:alerted){
  $tray.ShowBalloonTip(4000,'Bateria baixa',"Xiaomi: $b%",[Windows.Forms.ToolTipIcon]::Warning)
  $script:alerted=$true
 }
 if($b -gt $script:threshold){$script:alerted=$false}
 $points=@($script:samples | Where-Object {$_.Session -eq $script:session})
 $estimateLabel.Text='Coletando dados'
 if($points.Count -ge 2){
  $start=0
  for($j=1;$j -lt $points.Count;$j++){
   if([int]$points[$j].Battery -gt [int]$points[($j-1)].Battery){$start=$j}
  }
  $first=$points[$start]
  $hours=($now-[datetime]::Parse($first.Time,[Globalization.CultureInfo]::InvariantCulture)).TotalHours
  $drop=[int]$first.Battery-$b
  if($hours -ge 0.5 -and $drop -ge 10){
   $estimateLabel.Text=('~ {0:N1} h' -f ($b*$hours/$drop))
  }
 }
}

$script:lastBattery = $null
$script:lastConnected = $null
$script:disconnects = 0
$script:job = $null
$script:async = $null
$script:cache = $null
$script:nextScan = [datetime]::MinValue
$script:lastRead = 'N/D'
$script:pool = [runspacefactory]::CreateRunspace()
$script:pool.ApartmentState = 'MTA'
$script:pool.Open()
$worker = {
 param($cache,$full,$raw,$audioReady)
 $ErrorActionPreference = 'Stop'
 function Prop($d,$key) {
   if($d){try {(Get-PnpDeviceProperty -InstanceId $d.InstanceId -KeyName $key -ErrorAction Stop).Data} catch {}}
 }
 if($full -or !$cache){
   $devs = @(Get-PnpDevice -PresentOnly | Where-Object {$_.FriendlyName -match 'Xiaomi Sound Outdoor'})
   $main = $devs | Where-Object {$_.InstanceId -match '^BTHENUM\\DEV_'} | Select-Object -First 1
   $hfp = $devs | Where-Object {$_.InstanceId -match '0000111E'} | Select-Object -First 1
   $stereo = $devs | Where-Object {$_.Class -eq 'AudioEndpoint' -and $_.FriendlyName -match 'Stereo'} | Select-Object -First 1
   $mac = 'N/D'; $rawMac = $null
   if($main -and $main.InstanceId -match 'DEV_([0-9A-F]{12})'){
      $rawMac=$Matches[1]; $mac=$rawMac -replace '(..)(?!$)','$1:'
   }
   $profiles=@()
   if($devs.InstanceId -match '0000110B'){$profiles+='A2DP'}
   if($devs.InstanceId -match '0000111E'){$profiles+='HFP'}
   if($devs.InstanceId -match '0000110[CE]'){$profiles+='AVRCP'}
   $hw=@('XIAOMI SOUND OUTDOOR','Modelo informado: MDZ-38-DB','FCC ID informado: 2AIMRMDZ38DB','Entrada nominal: 5V / 3A',"MAC: $mac","Perfis: $($profiles -join ', ')","Vendor ID: $(Prop $main 'DEVPKEY_Bluetooth_DeviceVID')","Product ID: $(Prop $main 'DEVPKEY_Bluetooth_DevicePID')",'','COMPONENTES DETECTADOS')
   foreach($d in $devs){$hw+=@('', $d.FriendlyName,"Classe: $($d.Class)","Status PnP: $($d.Status)","Driver: $(Prop $d 'DEVPKEY_Device_DriverVersion')")}
   $cache=@{devs=$devs;main=$main;hfp=$hfp;stereo=$stereo;endpointName=$(if($stereo){$stereo.FriendlyName}else{'Sem endpoint stereo'});rawMac=$rawMac;profiles=$profiles;hw=$hw;time=[datetime]::Now;format='N/D'}
   if($stereo -and $audioReady){try {$cache.format=[XiaomiAudio]::GetFormat(($stereo.InstanceId -replace '^SWD\\MMDEVAPI\\',''))}catch{}}
 }
 $connected=$null
 if($cache.rawMac){
   try {
     Add-Type -AssemblyName System.Runtime.WindowsRuntime
     $null=[Windows.Devices.Bluetooth.BluetoothDevice, Windows.Devices.Bluetooth, ContentType=WindowsRuntime]
     $op=[Windows.Devices.Bluetooth.BluetoothDevice]::FromBluetoothAddressAsync([Convert]::ToUInt64($cache.rawMac,16))
     $method=[System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {$_.Name -eq 'AsTask' -and $_.IsGenericMethodDefinition -and $_.GetGenericArguments().Count -eq 1 -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1'} | Select-Object -First 1
     $task=$method.MakeGenericMethod([Windows.Devices.Bluetooth.BluetoothDevice]).Invoke($null,@($op))
     if($task.Wait(1500)){ $bt=$task.Result; if($bt){try{$connected=$bt.ConnectionStatus.ToString() -eq 'Connected'}finally{$bt.Dispose()}}}
   }catch{}
 }
 $battery=Prop $cache.hfp '{104EA319-6EE2-4701-BD47-8DDBF425BBE5} 2'
 $volume=$null
 if($cache.stereo -and $audioReady){try{$volume=[XiaomiAudio]::GetVolume(($cache.stereo.InstanceId -replace '^SWD\\MMDEVAPI\\',''))}catch{}}
 $lines=@()
 if($raw){
   foreach($d in $cache.devs){$lines+=@('', $d.FriendlyName);try{foreach($prop in (Get-PnpDeviceProperty -InstanceId $d.InstanceId)){$lines+="$( $prop.KeyName ): $($prop.Data -join ', ')"}}catch{$lines+=$_.Exception.Message}}
 }
 [pscustomobject]@{Cache=$cache;Connected=$connected;Battery=$battery;Volume=$volume;Raw=$lines;IsRaw=$raw}
}
function Add-Log($message){
 $script:log+= "$(Get-Date -Format 'HH:mm:ss') | $message"
 $script:log=@($script:log | Select-Object -Last 500)
 $historyBox.Lines=[string[]]$script:log
}
function Start-Scan([bool]$full=$false,[bool]$raw=$false){
 if($script:job){return}
 $full=$full -or !$script:cache -or (([datetime]::Now-$script:cache.time).TotalSeconds -ge 30)
 $script:job=[powershell]::Create()
 $script:job.Runspace=$script:pool
 [void]$script:job.AddScript($worker.ToString()).AddArgument($script:cache).AddArgument($full).AddArgument($raw).AddArgument($audioReady)
 $script:async=$script:job.BeginInvoke()
 $refresh.Enabled=$false; $diagnose.Enabled=$false
}
function Finish-Scan {
 if(!$script:job -or !$script:async.IsCompleted){return}
 try{
   $r=$script:job.EndInvoke($script:async) | Select-Object -Last 1
   if(!$r){throw 'Consulta sem resultado'}
   $script:cache=$r.Cache
   $c=$r.Connected
   $statusLabel.Text=if($c -eq $true){'Conectado'}elseif($c -eq $false){'Desconectado'}elseif($r.Cache.main){'Conexão não confirmada'}else{'Não detectado'}
   if($null -ne $c){
     if($script:lastConnected -eq $true -and $c -eq $false){$script:disconnects++}
     if($script:lastConnected -ne $c){Add-Log "Conexao: $c"}
     $script:lastConnected=$c
   }
   $lossLabel.Text="$script:disconnects"
   $b=$r.Battery
   if($null -ne $b -and $b -ge 0 -and $b -le 100){
      $batteryLabel.Text="$b%"
      $script:lastRead=Get-Date -Format 'HH:mm:ss'
      if($c -ne $true){$batteryLabel.Text='—'}
      if($c -eq $true){Record-Battery ([int]$b)}else{$estimateLabel.Text='Sem conexão';$tray.Text='Xiaomi - sem leitura atual';Reset-Tray;$script:session=[guid]::NewGuid().ToString();$script:lastSample=[datetime]::MinValue}
      if($script:lastBattery -ne $b){Add-Log "Bateria reportada: $b%";$script:lastBattery=$b}
      $batteryLabel.ForeColor=if($b -le $script:threshold){[Drawing.Color]::OrangeRed}else{$accent}
   }else{$batteryLabel.Text='—';$estimateLabel.Text='Sem dados';$tray.Text='Xiaomi - sem leitura';Reset-Tray;$script:session=[guid]::NewGuid().ToString();$script:lastSample=[datetime]::MinValue}
   $batteryLabel.Level=if($c -eq $true -and $batteryLabel.Text -match '^\d+%$'){[int]$b}else{-1}
   if($batteryLabel.Level -lt 0){$batteryLabel.ForeColor=$muted}
   $batteryLabel.Invalidate()
   $statusLabel.ForeColor=if($c -eq $true){$accent}else{$muted}
   $volumeLabel.Text=if($null -ne $r.Volume){"$($r.Volume)%"}else{'N/D'}
   $modeLabel.Text=$r.Cache.profiles -join ' / '
   $readLabel.Text=$script:lastRead
   $formatLabel.Text=$r.Cache.format
   $audioBox.Lines=[string[]]@('FORMATO DE AUDIO WINDOWS (WASAPI)',"Endpoint: $($r.Cache.endpointName)","Volume: $($volumeLabel.Text)","Formato: $($r.Cache.format)",'','Formato de mixagem Windows nao equivale ao codec Bluetooth.')
   $hardwareBox.Lines=[string[]]($r.Cache.hw+@('',"Ultima consulta de bateria: $script:lastRead"))
   if($r.IsRaw){$debugBox.Lines=[string[]]$r.Raw;Show-Page6 4}
 }catch{
   $statusLabel.Text='Falha na consulta • veja Histórico'
   $batteryLabel.Text='—';$batteryLabel.Level=-1;$batteryLabel.Invalidate()
   $tray.Text='Xiaomi • consulta falhou'
   Reset-Tray
   Add-Log "Erro: $($_.Exception.Message)"
 }
 finally{
   $script:job.Dispose();$script:job=$null;$script:async=$null
   $refresh.Enabled=$true;$diagnose.Enabled=$true
   $script:nextScan=[datetime]::Now.AddSeconds($script:seconds)
 }
}
$refresh.Add_Click({Start-Scan $true})
$diagnose.Add_Click({Start-Scan $true $true})
$export.Add_Click({
    $dialog = New-Object Windows.Forms.SaveFileDialog
    $dialog.Filter = 'Relatorio TXT (*.txt)|*.txt'
    $dialog.FileName = 'Xiaomi-V1.1-Relatorio.txt'

    if ($dialog.ShowDialog() -eq 'OK') {
        @(
            "Bateria: $($batteryLabel.Text)"
            "Volume: $($volumeLabel.Text)"
            "Conexao: $($statusLabel.Text)"
            $audioBox.Text
            $hardwareBox.Text
            $historyBox.Text
            $debugBox.Text
        ) | Out-File -LiteralPath $dialog.FileName -Encoding UTF8
    }

    $dialog.Dispose()
})


$timer=New-Object Windows.Forms.Timer
$timer.Interval=200
$timer.Add_Tick({
 Finish-Scan
 if($auto.Checked -and !$script:job -and [datetime]::Now -ge $script:nextScan){Start-Scan}
})
$form.Add_Shown({
 Start-Scan $true
 $timer.Start()
 if($mini.Checked){$form.WindowState='Minimized'}
})
$form.Add_FormClosed({
 $tray.Visible=$false;if($script:ownedIcon){$tray.Icon.Dispose()};$tray.Dispose()
 $timer.Stop();$timer.Dispose()
 if($script:job){$script:job.Stop();$script:job.Dispose()}
 $script:pool.Dispose()
 if($script:windowIcon){$script:windowIcon.Dispose();$script:windowIcon=$null}
})
# A janela pode ficar oculta sem encerrar o loop de mensagens.
[Windows.Forms.Application]::Run($form)
