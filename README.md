# Fantasy RPG for Roblox

A Roblox role-playing game set in a Dungeons & Dragons-style fantasy world.

So far there is one combat room, built to find out whether fighting feels good:
you play the Bulwark (sword and shield) against small groups of Gloamlings. See
[Play the combat room](#play-the-combat-room).

The code lives here as files, and a free tool called
[Rojo](https://rojo.space/docs/v7/) copies it into Roblox Studio while you work.

## What is in here

| Path | What it is for | Where it appears in Studio |
| --- | --- | --- |
| `src/server` | Code that runs only on Roblox's servers | ServerScriptService > Server |
| `src/client` | Code that runs on each player's device | StarterPlayer > StarterPlayerScripts > Client |
| `src/shared` | Code that both sides can use | ReplicatedStorage > Shared |
| `default.project.json` | Tells Rojo which folder goes where | |
| `tests` | Checks for the dice and hit rules, run outside Studio | |
| `rokit.toml` | Records which version of Rojo this project uses | |

File endings matter: `.server.luau` becomes a Script, `.client.luau` becomes a
LocalScript, and plain `.luau` becomes a ModuleScript.

## First-time setup

You need a Windows PC or a Mac with
[Roblox Studio](https://create.roblox.com/) installed. Open Studio and sign in
once before you start.

### 1. Download this project

On the [repository page](https://github.com/jasouthi/Test), choose
**Code > Download ZIP**, then unzip it somewhere easy to find, such as
Documents. If you already use Git, you can run this instead:

```sh
git clone https://github.com/jasouthi/Test.git
```

### 2. Open a terminal in the project folder

Open the folder that contains `default.project.json`.

- **Windows:** click the File Explorer address bar, type `powershell`, and
  press Enter.
- **Mac:** open the Terminal app, type `cd ` (with a space after it), drag the
  folder onto the window, and press Return.

### 3. Install Rokit

[Rokit](https://github.com/rojo-rbx/rokit) installs the right version of Rojo
for you. These are its official install commands. They download and run a script
from the Rokit project, so copy them exactly.

**Windows (PowerShell):**

```powershell
Invoke-RestMethod https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.ps1 | Invoke-Expression
```

**Mac (Terminal):**

```sh
curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | bash
```

The installer changes your PATH, the list of places your computer looks for
commands, so `rokit` will not work until you do this:

- **Windows:** restart your PC.
- **Mac:** close the terminal.

Then repeat step 2 to open a new terminal in the project folder.

**Windows, without restarting right now:** paste this into the PowerShell window
you already have open, then carry on with step 4 in that same window.

```powershell
$env:Path += ";$env:USERPROFILE\.rokit\bin"
```

This only fixes that one window. Restart your PC later so that `rokit` and
`rojo` work in every new window.

### 4. Install Rojo

```sh
rokit install
```

Rokit asks whether you trust `rojo-rbx/rojo`. That is the official Rojo
project, so answer yes. Then check that it worked:

```sh
rojo --version
```

You should see `Rojo 7.8.1`.

### 5. Install the Rojo plugin in Studio

Close Roblox Studio. Then, in the same terminal window you used for step 4
(PowerShell on Windows, Terminal on a Mac), run:

```sh
rojo plugin install
```

This gives you the plugin that matches your Rojo version.

## Sync the code into Studio

1. In the project folder, build a starter place file:

   ```sh
   rojo build -o FantasyRPG.rbxl
   ```

   You only need to do this the first time. Running it again replaces
   `FantasyRPG.rbxl`, including anything you built in Studio and saved there.

2. Double-click `FantasyRPG.rbxl` to open it in Roblox Studio.

3. Back in the terminal, start Rojo and leave the window open:

   ```sh
   rojo serve
   ```

   It should say `Rojo server listening` with the address `localhost` and port
   `34872`.

4. In Studio, open the **Plugins** tab, click **Rojo**, then click **Connect**.
   If Studio asks for permission to connect to `localhost`, allow it. That
   address is your own computer.

### Check that it works

1. In Studio, open the **Output** window (look under the **View** or **Window**
   menu).
2. Press **Play**. Output should show both of these lines, in either order:

   ```text
   [SyncCheck] Server code is synced
   [SyncCheck] Client code is synced
   ```

3. Press **Stop**.
4. To see live syncing, open `src/shared/SyncCheck.luau` in a text editor,
   change `is synced` to `is synced live`, and save. Press **Play** again and
   the new words should appear. Change it back when you are done.

## Play the combat room

Finish the setup above, then press **Play** in Studio and walk forward.

| | Computer | Phone |
| --- | --- | --- |
| Attack (hold to keep swinging) | Left mouse button | Attack button |
| Shield Slam | Q | Shield Slam button |

- Each attack rolls a 20-sided die on the server and adds your Might (3).
  Reaching the Gloamling's Guard (12) deals full damage, lower deals half, and a
  natural 20 deals double.
- Shield Slam spins a big die, then makes one roll against everyone in front of
  you. It knocks them back and makes them chase you.
- A Gloamling swells and turns red before it strikes. Step away to dodge.
- Clear the room and another group arrives five seconds later.

To see it as a phone would, turn on Studio's device emulator. To try it with
friends, use Studio's option to test with a local server and two players.

### Change how it feels

Speeds, damage, ranges, dice sizes and sounds are all in
`src/shared/CombatConfig.luau`. Change a number, save, and press **Play** again.
Good ones to try first are `Cooldown`, `HitDelay` and `KnockbackSpeed`.

## Everyday use

1. Open your place in Studio.
2. Run `rojo serve` in the project folder.
3. Click **Connect** in the Rojo plugin.
4. Edit code in the `src` folder, not in Studio. Rojo copies from files to
   Studio, so script changes made in Studio can be overwritten.
5. Press Ctrl+C in the terminal to stop Rojo when you finish.

Save your place in Studio as usual to keep anything you build there, such as
terrain. Place files are not stored in this repository.

## If something goes wrong

| Problem | Try this |
| --- | --- |
| `rokit` or `rojo` is not recognized | On Windows, restart your PC, or use the PowerShell line at the end of setup step 3 to fix just the window you have open. On a Mac, close every terminal window and open a new one. |
| `rojo` cannot find a project file | Your terminal is in the wrong folder. Repeat step 2 of the setup. |
| Rojo is missing from the Plugins tab | Restart Studio. If it is still missing, run `rojo plugin install` again. |
| The plugin cannot connect | Check that `rojo serve` is still running and that the plugin shows `localhost` and `34872`. |
| The plugin reports a version mismatch | Run `rojo plugin install`, then restart Studio. |
| No messages in Output | Check that the plugin says it is connected, then press **Stop** and **Play** again. |

## Keep secrets out

This repository is public. Never add passwords, Roblox API keys, or your
Roblox login cookie to any file here.
