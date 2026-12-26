Add-Type -AssemblyName System.Drawing
$sheet=[Drawing.Bitmap]::new("$PSScriptRoot/roboport.png")
function ColorOf($s){[Drawing.ColorTranslator]::FromHtml("#$s")}
function Stroke($c,$w,$x,$y,$u,$v){
 $p=[Drawing.Pen]::new((ColorOf $c),$w)
 $g.DrawLine($p,$x,$y,$u,$v)
 $p.Dispose()
}
function Paint-Port($cx,$cy,$width,$offset,$sourceSize){
 $p=$sheet.Clone([Drawing.Rectangle]::new($offset,0,$sourceSize,$sourceSize),$sheet.PixelFormat)
 $g.DrawImage($p,[Drawing.Rectangle]::new(($cx-$width/2),($cy-$width/2),$width,$width))
 $p.Dispose()
}
foreach($size in 144,576){
 $b=[Drawing.Bitmap]::new($size,$size)
 $g=[Drawing.Graphics]::FromImage($b)
 $g.ScaleTransform(($size/144),($size/144))
 $g.InterpolationMode='HighQualityBicubic'
 $g.PixelOffsetMode='HighQuality'
 $g.Clear((ColorOf '202327'))
 foreach($n in 0,48,96){
  $brush=[Drawing.SolidBrush]::new((ColorOf '76461d'))
  $g.FillRectangle($brush,$n,(96-$n),48,48)
  $brush.Dispose()
 }
 for($n=0;$n -le 144;$n+=12){
  Stroke '373535' 1 $n 0 $n 144
  Stroke '373535' 1 0 $n 144 $n
 }
 foreach($n in 0,48,96){
  $pen=[Drawing.Pen]::new((ColorOf 'e2912e'),2)
  $g.DrawRectangle($pen,($n+1),(97-$n),46,46)
  $pen.Dispose()
 }
 $g.SmoothingMode='AntiAlias'
 foreach($n in 0,180){
  $state=$g.Save()
  $g.TranslateTransform(72,72)
  $g.RotateTransform($n)
  Stroke '121315' 7 0 0 51 -51
  foreach($v in 23,31,39){Stroke 'ffcf36' 4 $v (-$v) ($v+5) (-$v-5)}
  foreach($c in '101516','87fc57'){
   $w=if($c -eq '101516'){8}else{4}
   Stroke $c $w -44 -44 -25 -44
   Stroke $c $w -44 -46 -44 -25
  }
  $g.Restore($state)
 }
 Paint-Port 126 18 28 64 32
 Paint-Port 18 126 28 64 32
 Paint-Port 72 72 76 0 64
 $path=if($size -eq 144){"$PSScriptRoot/../RoboportNetworkManager_1.0.0/thumbnail.png"}else{"$PSScriptRoot/icon.png"}
 $b.Save($path,[Drawing.Imaging.ImageFormat]::Png)
 $g.Dispose();$b.Dispose()
}
$sheet.Dispose()
