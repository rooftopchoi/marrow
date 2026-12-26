param([string]$out,[int]$cols,[string]$files,[string]$crop="0,0,640,360",[int]$scale=1)
Add-Type -AssemblyName System.Drawing
$c=$crop.Split(',')|%{[int]$_}; $f=$files.Split(','); $rows=[math]::Ceiling($f.Count/$cols)
$w=$c[2]*$scale; $h=$c[3]*$scale
$b=New-Object Drawing.Bitmap(($w*$cols),($h*$rows)); $g=[Drawing.Graphics]::FromImage($b)
$g.InterpolationMode='NearestNeighbor'; $g.PixelOffsetMode='Half'
for($i=0;$i -lt $f.Count;$i++){ $m=[Drawing.Image]::FromFile((Resolve-Path ("shots/"+$f[$i]+".png")))
 $d=New-Object Drawing.Rectangle(($i%$cols*$w),([math]::Floor($i/$cols)*$h),$w,$h)
 $s=New-Object Drawing.Rectangle($c[0],$c[1],$c[2],$c[3]); $g.DrawImage($m,$d,$s,'Pixel'); $m.Dispose() }
$b.Save((Join-Path (Get-Location) ("shots/"+$out+".png"))); $g.Dispose(); $b.Dispose()
