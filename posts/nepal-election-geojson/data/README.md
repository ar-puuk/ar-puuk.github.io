# nepal-constituency.gpkg

Boundaries of Nepal's 165 House of Representatives (federal parliament) constituencies, plus one
extra polygon for the national parks (`CON = 0`, `DISTRICT = "National Parks"`), which belong to
no constituency. 166 features in total, multipolygons in WGS 84 (EPSG:4326), in one layer named
`nepal-constituency`.

## Source

Built from `data/Nepal Election Constituencies (FINAL).geojson` in Akash Adhikari's
[eon_election_analysis](https://github.com/akashadhikari/eon_election_analysis) repository:

<https://github.com/akashadhikari/eon_election_analysis/blob/main/data/Nepal%20Election%20Constituencies%20(FINAL).geojson>

Downloaded on 2026-11-30. That repository is released under the WTFPL license. The attributes
and the feature order are kept as published; the shapes were cleaned as described below.

## Fields

| Field        | Meaning                                                        |
|--------------|----------------------------------------------------------------|
| `OBJECTID_1` | Feature id from the source                                     |
| `DISTRICT`   | District name, in capitals (for example `ACHHAM`)              |
| `CON`        | Constituency number within the district (`0` = national parks) |
| `STATE`      | Province name (for example `Sudurpaschim`)                     |
| `Shape_Leng` | Perimeter, in degrees (recomputed after the clean-up)          |
| `Shape_Area` | Area, in square degrees (recomputed after the clean-up)        |

## Changes from the source GeoJSON

[`nepal-constituency.R`](nepal-constituency.R) downloads the source file and makes these changes
(run it from the project root: `Rscript posts/nepal-election-geojson/data/nepal-constituency.R`).
All of it is planar geometry on the source's longitude/latitude coordinates. The areas below are
approximate conversions to km².

1. **Invalid rings repaired.** Three polygons had self-intersecting rings: National Parks 0,
   Dhanusha 4 and Mustang 1. `sf::st_make_valid()` fixed them.
2. **Overlaps removed.** Five pairs of neighbouring constituencies claimed the same ground. Each
   overlap stays with the constituency listed first in the source and is cut out of the other
   one (the one listed second):

   | Kept by        | Cut from   | Overlap (km²) |
   |----------------|------------|--------------:|
   | Baitadi 1      | Darchula 1 |         0.320 |
   | Bajhang 1      | Darchula 1 |         0.295 |
   | Arghakhanchi 1 | Gulmi 1    |         0.092 |
   | Manang 1       | Mustang 1  |         0.003 |
   | Dolpa 1        | Mustang 1  |         0.001 |

3. **Gaps filled.** There were 1,047 slivers between neighbouring constituencies that belonged to
   none of them, about 0.6 km² in total. Most were a few square metres; the largest was
   0.15 km². Each one was added to the neighbour it shares the longest border with. The merges
   themselves leave hairline slivers from floating-point rounding, so the step repeats until none
   are left. The last two (each about 0.0025 m²) were widened by 10⁻⁸ degrees (about 1 mm) before
   merging, so that they close.
4. **`Shape_Leng` and `Shape_Area` recomputed** from the cleaned shapes.

The result is a clean coverage: every polygon is valid, no two constituencies overlap, and
together they form one outline with no holes. The country outline gained the 0.6 km² of filled
gaps. Darchula 1 lost 0.55 km²; Gulmi 1 gained 0.36 km², Bajhang 1 gained 0.04 km² and Mustang 1
gained 0.02 km². Every other constituency changed by less than 0.005 km².

Interior holes were kept where another polygon fills them: the 14 holes in the National Parks
polygon, the one in Dolpa 1 and the one in Rupandehi 5 each contain neighbouring constituencies.
Filling those holes would make the polygons overlap.
