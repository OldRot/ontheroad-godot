# Off-road SUV — Art Direction Brief

## Target
A heavy late-1970s/1980s 4x4 utility truck inspired by the supplied reference. The vehicle must read as a purposeful off-road machine rather than a modern luxury SUV.

## Silhouette priorities
- Long, tall, squared armored body.
- Short raised hood and steep windshield.
- Four side doors plus a closed rear cargo section.
- Large off-road tires, wide fender flares, high ground clearance.
- Heavy front bumper, split grille, winch, roof rail and auxiliary lamps.

## Shape language
- Chunky, rectilinear armor panels with 1–3 cm bevels.
- Sparse curves limited to wheel arches, lamps and winch hardware.
- Strong horizontal shoulder line and a high roofline.
- Parts overlap slightly in depth to avoid coplanar z-fighting.

## Materials
- Brushed graphite body paint: roughness 0.48, metallic 0.72.
- Secondary armor panels: slightly lighter graphite, roughness 0.58.
- Raw dark metal: roughness 0.66, metallic 0.85.
- Rubber: near-black tread with a slightly dusty raised sidewall, roughness 0.90–0.98, metallic 0.
- Wheel construction: staggered mud-terrain tread blocks, reinforced six-spoke steel rim, visible hub cap and bolts.
- Smoked glass: dark blue-grey, alpha 0.55, roughness 0.12.
- Warm headlight emission and red rear/amber beacon emission.

## Technical frame
- Engine: Godot 4.7, GL Compatibility renderer, eventual Android export.
- Units: metres. Vehicle target dimensions: 2.75 m wide, 6.8 m long, 3.25 m tall.
- Body and wheels are separate glTF assets with stable named pivots.
- Wheel radius: 0.66 m. Front axle: local +Z 2.02 m. Rear axle: local -Z 2.02 m.
- Collision remains a simple VehicleBody3D box, independent from render meshes.
- High-detail body and simplified LOD body are exported separately.
- Texture budget: 2K maximum; procedural materials for first production pass.

## Validation
- Clay hero render for silhouette.
- Front three-quarter, side and rear renders for part readability.
- Godot import must preserve metre scale and forward axis.
- Front wheels must visibly steer with A/D; rear wheels must not.
