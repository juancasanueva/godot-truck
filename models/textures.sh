#!/bin/bash
# Turns the scans in models/source and the fresh bakes into the game's textures. Needs ImageMagick 7.
set -e
cd "$(dirname "$0")/.."
SRC=models/source
W="-define webp:exact=true -define webp:method=4 -quality"
# Foliage: spread the colour under the transparent pixels, so mipmaps never bleed black.
leaf() { # in out size alpha?
	magick "$1" -resize "$3" \( +clone -channel RGBA -blur 0x3 +channel \) \( -clone 0 -channel RGBA -blur 0x12 +channel \) \
		\( -clone 0 -clone 1 -compose DstOver -composite -clone 2 -compose DstOver -composite -alpha off \) \
		\( -clone 0 -alpha extract \) -delete 0-2 -alpha off -compose CopyOpacity -composite $W 92 "$2"
}
leaf $SRC/bough_color.png scenery/trees/boughs_color.webp 2048x2048 &
leaf $SRC/bough_normal.png scenery/trees/boughs_normal.webp 2048x2048 &
leaf $SRC/far_color.png scenery/trees/far_color.webp 2048x2048 &
leaf $SRC/far_normal.png scenery/trees/far_normal.webp 2048x2048 &
wait
# Ground: colour + height, and normal.xy + roughness + occlusion.
ground() { # scan name size
	local s=$SRC/$1/$1
	magick ${s}_diff_2k.jpg -resize $3 \( ${s}_disp_2k.jpg -resize $3 -colorspace Gray -auto-level \) -alpha off -compose CopyOpacity -composite $W 90 scenery/ground/$2_color.webp
	magick \( ${s}_nor_gl_2k.jpg -resize $3 -separate -delete 2 \) \( ${s}_arm_2k.jpg -resize $3 -separate -delete 2 -reverse \) \
		-set colorspace sRGB -channel RGBA -combine $W 92 scenery/ground/$2_detail.webp
}
ground rocky_trail trail 2048x2048 &
ground forrest_ground_01 meadow 2048x2048 &
ground forest_ground_04 needles 1024x1024 &
ground mossy_rock rock 1024x1024 &
ground gray_rocks scree 1024x1024 &
ground snow_02 snow 1024x1024 &
wait
for k in diff nor_gl arm; do magick $SRC/pine_bark/pine_bark_${k}_2k.jpg -resize 1024x1024 $W 88 scenery/trees/bark_$k.webp & done
model() { # folder prefix out size
	for k in diff nor_gl arm; do
		local f=$(ls $SRC/$1/textures/$2_${k}_*.* 2>/dev/null | head -1)
		[ -n "$f" ] && magick "$f" -resize $4 $W 88 $3_$k.webp
	done
}
model rock_moss_set_02 rock_moss_set_02 scenery/rocks/grey 2048x2048 &
model rock_moss_set_01 rock_moss_set_01 scenery/rocks/warm 1024x1024 &
model boulder_01 boulder_01 scenery/rocks/boulder 1024x1024 &
model rock_face_02 rock_face_02 scenery/rocks/cliff 1024x1024 &
model tree_stump_01 tree_stump_01 scenery/rocks/stump 1024x1024 &
model fern_02 fern_02 scenery/plants/fern 1024x1024 &
model dandelion_01 dandelion_01 scenery/plants/dandelion 1024x1024 &
model periwinkle_plant periwinkle_plant scenery/plants/periwinkle 1024x1024 &
wait
# Bakes are kept as WebP: a tenth of the size of the PNGs.
for f in truck/skin/*.png cargo/skin/*.png scenery/skin/*.png scenery/village/skin/*.png; do
	[ -e "$f" ] || continue
	(magick "$f" $W 92 "${f%.png}.webp" && rm "$f") &
done
wait
