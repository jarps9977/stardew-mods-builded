# Oikawa Tooru

Content Patcher pack สำหรับโออิคาวะ โทรุ วัยผู้ใหญ่จาก Haikyu!!

## สถานะ

- โครงสร้างจาก `../New NPC Template`
- วันเกิด Summer 20
- NPC ID ในเซฟ `Gego.OikawaTooru_Oikawa`
- `Enabled` เริ่มต้นเป็น `false` ระหว่างรอทดสอบในเกม ส่วนฉากหัวใจ ความรัก และเทศกาลเปิดไว้เมื่อเปิดแพ็ก
- บทภาษาอังกฤษครบ 183 บทจาก [ร่างที่อนุมัติ](assets/dialogue/English-Dialogue-Draft.md) รวมฉากหัวใจที่ 2, 4, 6, 8, 10 และ 14 หัวใจ
- Content Patcher อ่านชีตตัวเดินขนาด 64 × 416 px จาก `assets/img/main.png`, `assets/img/volleyball.png` และ `assets/img/winter.png` ส่วนภาพสนทนา 12 สีหน้าใช้ `assets/img/portraits2.png`
- พรีวิวชุดเดินใช้ `assets/img/oikawa-sprite-*.png` ภาพสนทนาใช้ `assets/img/portraits.png` และคัตซีนใช้ `assets/img/volleyball.png` กับ `assets/img/cutscene-props.png`
- ฉากหัวใจใช้แผนที่และเพลงจากเกม ชุดแข่งและภาพสีหน้าจากแพ็ก รวมถึงพร็อพขนมปัง ชา โทรศัพท์ และจานจาก `assets/img/cutscene-props.png`
- แผนที่ปุ่ม M ใน NPC Map Locations โหมด Default ใช้ไอคอนหน้า 16 × 15 px จาก `assets/img/map-marker-game.png` โดย Content Patcher วางไอคอนต่อท้ายชีตสไปรต์ทั้งสามชุดที่ `Y: 416` และตั้ง `MarkerCropOffset` ให้ตรงกัน
- Preview แสดงไอคอนขนาดเกมของโออิคาวะบนแผนที่เดียวกับ Gojo, Suguru และ Quinn โดยอ่านไอคอนของ NPC อื่นจากม็อดที่ติดตั้ง ตัวเลือกภาพต้นแบบจะสลับเฉพาะโออิคาวะไปใช้ `assets/img/map-marker.png` ขนาด 155 × 145 px ที่สร้างด้วย ImageGen จากหน้าตรงชุดวอร์มใน `assets/img/portrait/ChatGPT Image Dec 9, 2026, 02_43_16 PM.png`
- Lookup Anything ใช้เซ็ต Portrait ของเกมสำหรับหน้าข้อมูล NPC
- ต้นฉบับภาพใบหน้าและภาพอ้างอิงอยู่ใน `assets/img/portrait` และ `assets/img/source`
- ดูคู่มือโครงสร้างที่ `../New NPC Template/README.md`

## ขั้นตอน

1. ตั้งโปรเจกต์
2. รออนุมัติภาพจาก Preview
3. เตรียมบทพูดและรออนุมัติ
4. เขียนแพตช์และอีเวนต์
5. ทดสอบและแก้บั๊ก
6. ตรวจงาน

## ภาพสำหรับอนุมัติ

- ใช้ ImageGen ทุกครั้งที่ทำงานเกี่ยวกับรูปภาพของแพ็ก
- เก็บภาพที่ Preview และ Content Patcher ใช้งานไว้ที่ `assets/img` โดยตรง รวมถึงภาพพื้นหลังของ Preview เก็บภาพอ้างอิงและไฟล์ต้นฉบับไว้ในโฟลเดอร์ย่อย
- เปิด [Preview](preview/index.html) เพื่อดูภาพขยาย
- Portrait v9 ขนาด 128 × 384 px จัด 2 คอลัมน์ 6 แถว อิงมุมหน้าจากภาพ 1 และใช้ทรงผม ช่วงคอ โทนสี และสีหน้าจากภาพ 3
- Portrait v8 ขนาด 128 × 384 px ใช้ภาพหน้าปกติที่อนุมัติเป็นฐานทั้ง 12 ช่อง ปรับเฉพาะคิ้ว ตา ปาก และสีแก้มตามสีหน้า
- Portrait v7 ขนาด 128 × 384 px จัด 2 คอลัมน์ 6 แถว และใช้ภาพหน้าปกติที่ผู้ใช้อนุมัติในช่อง 0
- Portrait v6 เป็นตัวเลือกมุมเฉียงตามภาพอ้างอิง ขนาด 128 × 384 px จัด 2 คอลัมน์ 6 แถว
- Portrait v5 ขนาด 128 × 384 px มี 12 สีหน้า จัด 2 คอลัมน์ 6 แถว
- Portrait v5 ใช้มุมหน้าตรง แนวกรามเรียว และช่อผมปัดออกตามภาพอ้างอิง
- Portrait ใช้สีหลัก #8ED4C7, #F7F9F8, #FAD9BE, #030404, #537B74, #3B3D42, #E8B594, #74ACA2 และเฉดเสริมสำหรับผม ผิว และเงาผ้า
- เปิด [พรีวิวสไปรต์](preview/index.html#sprite-preview) เพื่อดูชุดปกติ ชุดแข่ง และชุดหน้าหนาวที่ระยะซูมเดียวกัน
- สไปรต์แต่ละชุดขนาด 64 × 416 px กริด 4 คอลัมน์ × 13 แถว ช่องละ 16 × 32 px มีภาพ 35 เฟรมตรงตำแหน่งช่องของ Template
- เฟรม 0–15 เดินหน้า ขวา หลัง และซ้าย เฟรม 16–19 จูบไปขวา นั่ง ถือลูก และเซตลูก ตามลำดับ
- เฟรม 20–25 โบกมือและเล่นลูก เฟรม 28–29 ยื่นมือด้านข้าง เฟรม 44–50 ท่าพร้อมและก้าวเท้าเพิ่มเติม
- เตรียมสไปรต์ชุดปกติ ชุดแข่ง และชุดหน้าหนาวสำหรับตรวจในขั้นอนุมัติภาพ
- สร้างภาพด้วย ImageGen แล้วจัดลงช่องพิกเซลตามขนาดของเกม

### ImageGen prompts

#### portrait

```text
Create a transparent pixel-art PORTRAIT SPRITESHEET for an original fan-drawn Stardew Valley content pack depiction of adult Toru Oikawa from Haikyu (anime/manga appearance, no existing game artwork). Exactly TWO columns and THREE rows in a 2:3 canvas, six equally spaced cells with no dividers, letters or captions. All cells have identical center positions, bust crop, consistent scale and bottom baseline. Row 1 calm friendly neutral then broad happy smile; row 2 quietly sad then competitive determined frown; row 3 surprised then lightly blushing teasing smile. Same young adult man in all six: soft warm brown swept fluffy hair with a side-swept fringe, brown eyes, warm fair complexion, athletic build, ivory white volleyball warm-up jacket with deep teal collar and teal shoulder accents, no logos. Visible crisp hand-placed pixel clusters with a restrained palette, flat stepped shading, zero antialias or blur, midcentury farm RPG portrait legibility when every cell is sampled down to 64x64. Alpha outside the character, no shadow or background panels. Keep each character within its own cell. Pixel art, original fan illustration.
```

#### sprite

```text
Generate ONE transparent pixel-art game sprite sheet for adult Toru Oikawa from Haikyu, independently fan-drawn for a farming RPG. Exact canvas aspect 2:5, 4 columns by 5 rows, all 20 evenly spaced cells, no visible grid or gutters or labels. The final sheet will be sampled to 64 x 160 with each cell 16 x 32, so actual very low-res pixels and restrained details. Each cell same body scale, same centered foot anchor with 2 logical pixels below shoes. Character recognizable by warm brown fluffy side-swept hair, cream white volleyball warmup jacket with teal collar/shoulder stripes, black athletic shorts, white crew socks, teal sneakers. Row 1 faces down toward camera, left-to-right idle, step left, idle, step right. Row 2 faces SCREEN RIGHT in profile, same four frames. Row 3 faces up away from camera, same four frames. Row 4 faces SCREEN LEFT in profile, same four frames. Row 5 strictly left to right: kiss facing SCREEN RIGHT with both arms forward; sit relaxed front view; face down holding one small ivory teal volleyball near chest; face down arms up after setting one ivory teal volleyball overhead. 16x32-pixel chibi proportions, large readable head and tiny ankle joints, full bodies, crisp uniform pixel grid, hard-edged opaque pixels on true transparent alpha, no shadows, consistent outfit/palette/height. No duplicate fifth column; integrate all 20 clear isolated cells.
```


#### Portrait v2

ชุด 1

```text
Draw a new set of six dialogue portraits of adult anime character Tooru Oikawa (Haikyu!!) for a Stardew Valley content pack. Source image 1 is a local Satoru pixel portrait sheet: match ONLY its fine sparse single-pixel contour lines, zoom, stepped cel shading, tapered sculpted anime chin, eye size, natural mature proportions, large head close to the crop, subtle clean shading and fabric texture. Do not depict Satoru, white hair, blue eyes or black high neck. Use ref 2 for exact front Oikawa anatomy and fringe, ref 3 for hair silhouette, ref 4 for his playful expressions, ref 5 for exact white and light mint Aoba Johsai V-neck volleyball jersey with mint collar and piping. No accessories, varsity jacket, turtleneck, or background. Closely match Oikawa: a lean longer face with tapered pointed chin, slim half-lidded almond brown eyes, small asymmetrical self-assured smile, distinct layered curtain bangs with one short central point, larger sweeping curved leaf-like locks cresting toward the right at his temple and flipping out on both sides. Flat dark cool charcoal-brown hair, not burgundy or orange, light peach skin. The clothing at bottom is ivory-white with light vivid mint edges, not dark teal. Palette: #8ED4C7 main mint, #F7F9F8 off-white jersey and eye highlights, #FAD9BE light skin, #030404 thin deepest lines, #537B74 mint dark shadows, #3B3D42 charcoal hair and shadow, #E8B594 peach shadow and blush, #74ACA2 mid mint. Tiny transitional desaturated charcoal-brown shades in hair and iris are allowed for matching refs, keep the supplied 8 colors visually dominant. No cast shadows, background colors, lettering, grid, texture, thick outline, painterly blur, or chibi proportions. Canvas portrait 2:3, exactly TWO columns by THREE equal square rows, each cell one isolated full head and shoulders against actual alpha transparency with 2-3 native pixels padding above hair and at row edge, pixel-perfect fixed alignment. Artwork must look natural after downsampling to 64x64 pixels per cell: think in native 64x64 clusters, one-pixel outlines, distinct 1-4 pixel shading. All six wear same outfit and appear at the same scale and close three-quarter angle as the Satoru guide. Row 1: calm knowing closed-mouth smile, delighted wide open smile. Row 2: quiet sad downcast look, game-focused narrowed brows. Row 3: surprised slightly open mouth, playfully shy smirk with light blush. Preserve recognizable hair outline and face geometry through all six. No other objects.
```

ชุด 2

```text
Create six ADDITIONAL dialogue faces for the exact same Oikawa Toru character portrait sheet in reference image 1. I will append these three rows immediately below that original three-row sheet to make one continuous 2-column by 6-row atlas. Treat image 1 as the master line art: keep the outlined skull, all sweeping pointed bangs, cool charcoal-brown hair, lean angular chin, visible ear, head tilt, shoulder crop, scale, eye positions, spacing, viewing angle, light peach skin, ivory shirt and same seafoam mint open collar locked to the original. Match the original sparse 64-pixel clusters and fine line art. Only vary facial expression, plus an optional tiny cheek crease. Ref 2 is the anime for the first expression only: borrow the wink and impish mouth, no fingers, bottle, writing or shirt from it. Precisely two columns and three rows of square cells, full alpha cutout in every cell, no bounding frame or gutter, consistent silhouette and alignment, same color fields and no gradient. Target palette #8ED4C7 #F7F9F8 #FAD9BE #030404 #537B74 #3B3D42 #E8B594 #74ACA2 with subtly warm charcoal browns. Exact row-major order: row 1 left playful one-eye wink and crooked grin, right shy flustered with pink cheeks, brows up and eyes looking aside; row 2 left genuinely worried, brows raised toward center and slightly parted lips, right annoyed with a low flat mouth, weary narrowed eyes and one raised eyebrow; row 3 left neutral listening expression with steady eyes and eyebrows relaxed, right tender closed-eye smile with relaxed cheeks. Clearly distinguish all six eyes and mouths. Genuine transparency outside the person, no extra props, words, or effects. Aspect 2:3.
```

#### Portrait v4

```text
Draw a finished ORIGINAL pixel-art dialogue portrait atlas of adult Toru Oikawa from Haikyu. Source image 1 (Oikawa smiling) and image 2 (Oikawa calm) are IDENTITY and HEAD GEOMETRY references. Make a fresh portrait artwork, no scene or gesture tracing, no hand, no background. Image 3 is only cropping and pixel drawing style reference (Satoru); never copy Satoru's face, hair, or clothes. Image 4 is the Oikawa v3 prior atlas; maintain the jersey colors and 12 expressions but REPLACE the tilted three-quarter head in every cell with a fully STRAIGHT, head-on front view of Oikawa. Both ears visible and roughly same distance from center; eye corners level, bridge and tip of the nose centered, mouth and chin centered; ZERO head tilt or turn even for wink. Frontal face, the characteristic angular jaw, layered dark brown short hair with asymmetric flyaway tufts, warm brown eyes; adult proportions. CROPPING IMPORTANT: compose as an extreme close-up like Satoru sheet, most of each cell is the face and the hair; head and hair spans 90–96% width of every tile; hair lightly touches the top, temples close to cell edges; top of white and mint Aoba Johsai jersey collar at bottom edge, no broad shoulders, no chest, no negative space above scalp; chin near bottom 15% of each tile. Keep crisp strokes like finely drawn hand placed 64x64 pixel art, pronounced readable eyes, eyebrows, precise lip line, clean solid pixel clusters, strong enough value contrast around lashes and mouths, cel shaded light and darks with deliberate gentle midtones. No speckled outline, noise, painterly blur, halos, glow, dithering, text or borders. Prioritize legibility at actual 64×64 per portrait. Palette: #8ED4C7 #F7F9F8 #FAD9BE #030404 #537B74 #3B3D42 #E8B594 #74ACA2; desaturated warm brown hair shade and restrained transition tones are allowed. Deliver as EXACTLY 2 columns × 6 rows evenly laid out in 1:3 portrait canvas, 12 SQUARE cells, vertically continuous, true transparent alpha outside artwork. Row 1 calm confident closed-mouth smile and broad happy laugh with closed eyes. Row 2 sad downward eyes and determined. Row 3 surprise and closed-mouth blushing smirk. Row 4 playful one-eye wink and flustered blush. Row 5 worried and annoyed. Row 6 attentive neutral and tender eyes-closed smile. Keep facial anatomy and same validated front camera in all cells and only move eyebrows/lids/lips. No file title or visually drawn grids.
```

#### Portrait v5

```text
Redraw all twelve original pixel-art dialogue portraits of adult Tooru Oikawa (Haikyu) with specific likeness corrections. References 1, 2, 3 are Oikawa anime identity: match their narrow cheeks, pointed jaw and real hair silhouette. Reference 4 is the previous frontal portrait draft to REVISE: keep front-facing camera, close crop, 12 expressions, outfit/palette and cell order; intentionally change its cheeks, jaw, nose and entire hair outline. Reference 5 (Satoru in a local content pack) is only pixel portrait framing/shading reference. Anatomy correction: lean oblong male head, cheekbones only mildly prominent, flat cheeks, long tapered angular jaw with a distinct turn below each ear, narrow slightly squared pointed chin with no rounded cheeks. The portion between eyes and chin longer and slimmer; restrained lips, long well-defined straight nose. In each 64-pixel cell, aim about 36-38 pixels wide across visible skin near cheekbones (excluding ears), 23-25 pixels wide across skin at the jaw angle, and 10-12 pixels at base of chin. Head straight, both eyes on same line, eyes almond and brown, relaxed lids; no chibi, no broad cheek curves. Hair correction: exactly Oikawa's dark ashy-brown short airy hair from references. Subtle off-center broken part near the left of the viewer, one crooked lifted cowlick at the crown with a little space above it, distinct medium S-curved narrow locks, left fringe sweeps out to viewer-left, right fringe forms three staggered sideways pointy winged spikes toward viewer-right, a single small pointed bang falls toward center line of forehead. Tips curve outward rather than forming a round fluffy bowl. Some exposed pale forehead at both sides between locks, short tapered sides and nape. The whole mass should be noticeably narrower and less tall than the previous very full helmet, no heavy mirrored curtain bangs or giant curled wave over the eyes; only 3-4 purposeful hair divisions per side, no repetitive decorative strand lines. At final scale hair silhouette spans about 54–60 of 64 pixels and fits fully inside the upper edge; neck and Aoba Johsai ivory mint collar at bottom as in prior draft. Clearly drawn low-res line shapes and measured midtones. Main exact palette #8ED4C7 #F7F9F8 #FAD9BE #030404 #537B74 #3B3D42 #E8B594 #74ACA2, with muted brown transitions. True transparent alpha outside silhouettes, clean edge, no glows or shadows, no rendered borders or lettering. Exactly 2 columns × 6 rows, 12 square tiles edge-to-edge on 1:3 canvas; every tile same eye line and crop, all front views. Row 1 faint knowing smile then broad closed-eye laugh; row 2 quiet downcast and determined; row 3 surprised and blushing smirk; row 4 playful one-eye wink and flustered; row 5 worried and annoyed; row 6 attentive neutral and tender closed-eye smile. Use anime references for geometry only, draw all expressions anew.
```

#### Portrait v6

```text
Create a new original 12-expression pixel-art dialogue portrait atlas of adult Toru Oikawa, using the HEAD ANGLE from input 1, the official-looking mint-background full-body anime reference. Zoom mentally into just the head of input 1. Observe the actual angle: almost frontal but turned very slightly toward image right (viewer right), the closer cheek on the image-left side is subtly wider, both narrow eyes and both ears still readable, far eye only slightly foreshortened. The natural slight oblique eye line and chin position of the reference must be present in every portrait; only a subtle 10–15 degree turn, no full three-quarter view. Draw a fresh art asset, no backdrop, text or full body. Input 2 is an existing pack portrait of Oikawa: preserve its narrow long cheek and tapered defined jaw, thin mouth, narrow brown eyes, off-center part, small lifted cowlick and light upturned feathered tips; change the facial pose from straight-on to the attached reference and dress in input 1's ivory volleyball jersey with open V-neck and mint trim. Mirror nothing; reproduce the asymmetry and direction seen in input 1. Input 3 is a local Satoru sheet used only as sizing, zoom and hand-placed pixel-art style reference, never its hair or face. Crop each close around hair and face, very little shoulder and neck, narrow sleek ashy brown separated swept locks, no puffy silhouette. Skin in light peach and clean expressive pixel shapes in the eyes and mouth. Surface treatment crisp at 64x64 per expression: fine continuous lines, opaque stepped midtones, no speckle, alpha backdrop, no borders or labels. Requested main colors #8ED4C7 #F7F9F8 #FAD9BE #030404 #537B74 #3B3D42 #E8B594 #74ACA2 with subdued warm brown and subtle transition shades as needed. Exactly 2 columns and 6 rows of equal square tiles, tight seamless grid, 1:3 canvas. Same angle and placement in all 12. Row 1 slight confident smile and happy eyes-closed laugh. Row 2 sad downward glance and competitive determination. Row 3 surprised and blushing smile. Row 4 wink and flustered. Row 5 worried and annoyed. Row 6 attentive and tender closed-eye smile. Make eyes and brows clearly distinct across cells. Render the character once in this viewing angle with 12 different facial expressions.
```

#### ทดสอบหน้าปกติจากภาพพื้นมิ้นต์

PNG 64 × 64 px วางเทียบกับช่องแรกของ v6 ใน Preview ตาและปากอิงภาพเต็มตัวที่ผู้ใช้แนบในภาพเดียวกัน

```text
Create ONE square 64×64-in-design pixel-art dialogue portrait test of Tooru Oikawa, neutral slightly confident closed-mouth smile. Image 1 is the PRIMARY and ONLY reference for the exact eye drawing and mouth drawing. It is the mint poster: look at the ORIGINAL character's small head near the upper right, ignore all type and full body. Faithfully redraw the BOTH eyes and mouth of that head together and keep the same asymmetry: horizontally elongated subtle relaxed brown eyes with a very thin lower eyelid and restrained black upper lash, visible small white under the lids, irises partly covered by upper lids, outer corners slightly narrowed, far eye visibly a little narrower in the slight yaw; copy the angle and relative positions of the brows and lid corners. Match the small closed curved smile in image 1: a fine seam that gently lifts at the corners, especially the near corner, lips together, no teeth, no open grin, no extra lip contour. Preserve the delicate understated expression of the exact drawing. Image 2 is an anime close-up to clarify ocular anatomy only: same character, but do not borrow its intense expression or straight-on angle. Image 3 is the v6 draft atlas: match its subtle turn toward screen-right (not frontal and not full 3/4), tapered lean facial dimensions, colors, scale, and asymmetrical swept feathered hair; do not borrow v6 eyes or mouth. Image 4 is a local Satoru atlas for close crop and style only: sparse deliberate hard pixel contours at 64x64, believable anime facial anatomy, no dotted scatter. Draw fresh close-cropped head and very top of ivory volleyball jersey with mint V-neck using #8ED4C7 #F7F9F8 #FAD9BE #030404 #537B74 #3B3D42 #E8B594 #74ACA2 and limited muted warm brown transition shades. Hair dark brown swept laterally with lifted little cowlick, lean pointed chin; head almost fills cell like Satoru. Focus on accurately reproducing the original's specific eye and mouth geometry and face angle. Alpha transparent outside silhouette. No captions, borders, dots, face accessories, reference inset, other heads, or extra tiles.
```

#### Portrait v7

ภาพต้นแบบสีหน้าจาก [แผ่นออกแบบอนิเมะ](https://ogre.natalie.mu/media/news/comic/2014/0311/haikyuu_00.jpg?imdensity=1&imwidth=1200) และภาพที่ผู้ใช้แนบ

- แถว 1 ปกติ · หัวเราะ
- แถว 2 ก้มตาครุ่นคิด · จริงจัง
- แถว 3 ประหลาดใจ · เขินยิ้ม
- แถว 4 ขยิบตา · เขินจนพูดไม่ออก
- แถว 5 กังวล · หงุดหงิด
- แถว 6 ตั้งใจฟัง · หลับตาสงบ

```text
Create one transparent pixel-art dialogue portrait atlas of Oikawa Toru, exactly 2 columns × 6 rows of equal SQUARE cells packed tightly on a 1:3 canvas. Retain the exact look, hair, slim jaw, eye line, close crop, light mint and white V-neck and slight yaw toward viewer's right of image 1 (the approved Stardew mod portrait), uniformly throughout all twelve. Picture 2 is the official animation production facial reference sheet, image 3 is the adult-looking Oikawa closed-eye big smile reference, image 4 is the canon one-eye wink, and image 5 is the canon eyes-closed quiet face. Image 1 controls base geometry but each expression must use a matched set of eyes and mouth from the EXACT referenced face below. Do not create original generic expression symbols or change anatomy. Reproject the facial features to image 1's subtle angle when the expression reference is at another angle. No hand, sweat drops, props, lettering, background, added expression graphics or thick stylized eyes. Shade by deliberate 64x64-readable pixel clusters and clean solid contours; same palette #8ED4C7 #F7F9F8 #FAD9BE #030404 #537B74 #3B3D42 #E8B594 #74ACA2 with restrained warm-brown transitional colors; alpha transparent outside hair and shoulders without colored fringing.
Explicit row order:
Row 1 left approved portrait from image 1, right closed smiling eyes and wide open laughing mouth together from image 3.
Row 2 left lowered eyes and small mouth of the down-looking head in image 2 lower row immediately left of its central front face, right intense narrowed eyes and thin pressed mouth together from the lower central front face in image 2.
Row 3 left widened eyes and very small mouth together from the smaller head immediately right of image 2's lower central front face, right the approved neutral eyes and closed smirk unchanged plus a restrained #E8B594 cheek tint.
Row 4 left the asymmetrical wink and lopsided tongue-out smile from image 4 together, right the widened-eye and small mouth pair of row 3 left, with just the peach cheek tint as a flustered variation.
Row 5 left anxious sidelong eyes and slightly open small mouth together from the head immediately right of image 2's upper central front face, right narrowed sidelong eyes and the very small almost closed mouth together from the image 2 head immediately to the right of its upper central face; convey cool irritation.
Row 6 left relaxed eyes and subtle barely parted smile together from image 2's upper central front face, right restful closed eyes and restrained closed mouth together from image 5; the slight pleasant look can be suggested via cheek highlight, do not invent a grin.
Maintain the same outward hair tips, character and clothing in every cell. Keep expression variation restrained, recognizable, and tied to the displayed production references. No visible dividers. 12 total tiles in a 2 × 6 grid and no extra poses.
```

#### Portrait v8

ยึดภาพ `assets/img/oikawa-portrait-neutral-test.png` เป็นฐานทุกช่อง และคัดเฉพาะรายละเอียดสีหน้าจากฉบับวาดตามภาพต้นฉบับ

```text
Create a tightly registered expression sprite sheet using the EXACT pixel-art portrait shown in Reference 1 as the master frame. It must look as if the SAME bitmap was copied 12 times with only a few pixels around the eyebrows, eyes, mouth and optional cheek blush edited. No movement or redraw of hair, ear, face outline, jaw, nose, neck, shirt or shape. Preserve rightward yaw and slight tilt of Reference 1, its forehead placement and relative sizes. In Reference 2 find matching canon facial features; Reference 3 is only a guide for the twelve expressions (it is not the base image; do not use its head shape). Each expression stays at exactly the same pixel positions in a uniform square cell. Practice exact animation registration, no painterly style, no different framing, cropping or poses, no outlines outside the original shape. Use colors #8ED4C7 #F7F9F8 #FAD9BE #030404 #537B74 #3B3D42 #E8B594 #74ACA2 and the same muted browns already present in Reference 1. Keep a clear eye line and mouth at the same center as in Reference 1. Exact 2 columns × 6 rows of 12 equally spaced SQUARE cells, aspect 1:3, alpha outside portraits, no borders or words. Expression placement row-major: row 1 approved neutral small closed smile, then open laugh with relaxed closed smile eyes; row 2 concerned downcast with small mouth, then focused narrowed eyes and pressed mouth; row 3 wider surprised eyes and tiny open mouth, then neutral eyes and closed smile with mild warm peach blush; row 4 one-eye wink and playful crooked smile, then wide eyes with tiny open mouth and warm blush; row 5 worrying glance and small parted lips, then narrowed side eye and restrained small frown; row 6 attentive eyes and a slight parted smile, then peaceful closed eyes and a slim closed mouth. Derive eye and mouth shapes from the animation references. This sheet represents one stationary Oikawa portrait with 12 facial states, via localized changes to eyes/brows/lips only.
```
