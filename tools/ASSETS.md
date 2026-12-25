# Models in the place

ServerStorage.Store holds free Creator Store models. Every script was deleted after import.

| Name | Creator Store id | By |
| --- | --- | --- |
| HouseB | 84209724576666 | SuperLight2021 |
| Lounge | 15423987165 | JAKEDASnake676 |
| Furniture | 18385715221 | Geor705 |
| Piano | 16846304067 | BueMuir |
| Kitchen | 12488211785 | norekTHEgrate |
| Bed | 16847278288 | RegentBasil7621 |
| Radio | 8690799691 | xavier2007 |
| Spruces | 127842791600963 | Letaij |
| StreetLamp | 14212653287 | 9bsts |
| Van | 12163168181 | fireplane123456 |
| PoliceCar | 4128343988 | bearduckmonkey |
| PhoneBooth | 4900193185 | Robloxisforbab1e5 |
| Graveyard | 1493078976 | LiGhTninG_Squid |
| Shed | 9359074735 | GnomeCode |
| Church | 1645737992 | RismyRoblox |
| Fig | 11900728265 | harht |
| Clock | 15848217340 | titanicww2guy1912194 |
| Washer | 5351015088 | toric130 |
| Chair | 14401469013 | Soja4life |
| Basket | 120961822996948 | jfearlss |
| Pendant | 1619068969 | BeetleJuiceSix |
| Curtain | 3138863678 | ChukIesTheCIown |

ServerStorage.DoorCast holds the characters. `tools/build_people.luau` makes them from Roblox's own avatar bundles and items (all created by Roblox), and `python3 tools/studio.py people` rebuilds them.

| Character | Bundle | Items |
| --- | --- | --- |
| Mrs. Vale | 337 | hair 81688919, glasses 121390054, scarf 99860652, sweater 6984771334, skirt 9274449156 |
| Pip | 736, head of 321 | cap 348212308 |
| Officer Reed | 349 | hair 3814481268 |
| Sam | 321 | beard 158066137, hard hat 1080945 |
| Edith | 337 | hair 3814481268, coat 8648380153, skirt 9240776381 |
| Mimic and crawler | 416 | the crone's face |
| Smiler | 321 | teeth and eyes made from parts |
| Long Guest | 57, head of 321 | |

ServerStorage.DoorPeople: only `crone` (89632186896432, made with Roblox's mesh generator) is still used, for the jumpscare and the Mimic's face. Walks and idles come from Roblox's avatar animation packs; the ids are in `src/client/Motion.luau`.

Interface pictures (free Creator Store images, used by src/client/Client.luau):

| Use | Creator Store id | By |
| --- | --- | --- |
| Lined notepaper | 814669853 | teamchihuahua |
| Old paper | 4061980998 | Matroscin2 |
| Dark vignette | 192776776 | ask4kingbily |
| White vignette, tinted red in a hunt | 18720640136 | Bonv2_real |
| Camera static | 150468256 | yellowmarcus |

## Lobby

A bus depot ("Depot" section) and its waiting room ("Lobby" section) in `tools/build_map.luau`, built from parts 8,000 studs from the house. Players in the house don't see it at all.

Sounds, both free from Pro Sound Effects on the Creator Store: engine `9112938032` (1951 Chevy Suburban Truck 2), van doors `9116887564` (Metal Tank Impact).

## Piano

The piano job plays `9042154951`, "Something Peculiar (sting)", free from APMOfficial on the Creator Store.

## Page art (`art/`)

Icon, group emblem, five badge pictures and four thumbnails. All are captures of the game's rooms and its earlier characters, so they need taking again, with lettering in Special Elite. The page and badge text is in `art/roblox-page.md`.

## Voices

Everyone who speaks uses Roblox's own text-to-speech (`AudioTextToSpeech`), set up in `src/client/Voice.luau`. No recordings are used. Roblox limits how many lines can be made each minute and refuses some wordings; a line that can't be made is still shown as text.
