# Don't Answer the Door

A co-op horror game for 1 to 4 players on Roblox. Mind Edith's old house until 6 AM, and work out which visitors are really your neighbours.

![The game's thumbnail](art/thumbnail-4-dont-let-it-in.png)

**[Play it on Roblox](https://www.roblox.com/games/130341448235401)**

Someone knocks. They look right. They know your name. Look through the peephole, check the guest list, ring them at home and watch the cameras. Every impostor gets one thing wrong. Let the wrong one in and you'll have to hide.

- Five nights of story and six endings
- Four jobs: Doorkeeper, Watcher, Caller and Fixer
- Housework, random events and monsters that hunt you through the house
- A picture tutorial, and softer scares for anyone who wants them

| | |
| --- | --- |
| ![Tutorial page about the telephone](pictures/tutorial-telephone.jpg) | ![Choosing a van in the lobby](pictures/tutorial-van.jpg) |

The other pictures in `pictures/` show the endings, so they are spoilers.

## What's here

| Folder | Contents |
| --- | --- |
| `src/server` | The night itself: visitors, hunts, events, endings and saving |
| `src/client` | Screens, tutorial, hiding, held items, voices and ending scenes |
| `src/shared` | Settings (`Config.luau`) and all the story text (`Story.luau`) |
| `tools` | Scripts that build the house and characters and send the code to Studio |
| `design` | The first design plan, as a web page |
| `art` | Icon, thumbnails, badges and the text for the Roblox page |

The code here can be newer than the live game.

## Working on it

The scripts in `tools` talk to an open Roblox Studio window through Studio's MCP server. They were written for macOS and need edit access to the place set as `PLACE` in `tools/studio.py`.

```bash
python3 tools/studio.py scripts   # put src/ into the place
python3 tools/studio.py map       # rebuild the house
python3 tools/studio.py people    # dress the characters again
```

This repository is not a complete copy of the place. The house also uses free Creator Store models that are stored in the place and not included here; [tools/ASSETS.md](tools/ASSETS.md) lists them with their creators.
