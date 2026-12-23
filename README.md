<p align="center">
  <img src="docs/img/menu.jpg" alt="Belote main menu: two players at a green card table, with the buttons Nouveau jeu and Partie précédente" width="820">
</p>

<p align="center">
  <b>Belote</b>, the classic French card game, written in Pascal with Lazarus.<br>
  You play with Paul against Giovanni and Martiniel.
</p>

<p align="center">
  <a href="https://gabrielverite.com/belote/"><b>Play in the browser</b></a> ·
  <a href="https://github.com/In-Veritas/Belote/releases/latest"><b>Download for Windows</b></a> ·
  <a href="#rules">Rules</a> ·
  <a href="#building-from-source">Build</a>
</p>

Belote is another of my college projects in Pascal, made with
[Nijiiiiiii](https://github.com/Nijiiiiiii). It's a game I love playing with
my grandparents, so we built the whole table: the deal, the bidding, the
tricks, belote and rebelote, and three computer players to sit with you.
Years later I came back to it to finish what we had left on our to-do list,
fix the rules and make it playable in the browser.

The game itself is in French, like at my grandparents' table.

## The table

<p align="center">
  <img src="docs/img/jeu.jpg" alt="The card table during a trick: Paul at the top, Giovanni on the left, Martiniel on the right, your eight cards at the bottom, the playable ones raised" width="820">
</p>

Your cards are at the bottom. When it's your turn, the cards you're allowed
to play are raised and the others are dimmed; click one to play it (in the
browser, the keys 1 to 8 work too). The top of the table shows the score, the
trick number, the trump suit and who took.

<p align="center">
  <img src="docs/img/enchere.jpg" alt="The first bidding round: the turned-up card with the buttons Je prends and Une!" width="400">
  <img src="docs/img/resultat.jpg" alt="The end of a deal: Toi et Paul ont rempli le contrat, with the points of each team" width="400">
</p>

## Rules

The game follows the usual French rules; the full text is in the game, under
**Règles du jeu**.

- 32 cards, two teams of two. Each player gets 5 cards and the next card is
  turned up.
- **First round:** take the turned-up card's suit as trump (*Je prends*) or
  pass (*Une !*). **Second round:** name another suit or pass. If nobody
  takes, the cards are dealt again.
- The taker gets the turned-up card and 2 more cards, the others 3: everyone
  has 8.
- You must follow suit; at trumps you must play higher if you can; if you
  can't follow, you must trump (and overtrump an opponent) unless your
  partner is winning the trick.
- Trumps: jack 20, nine 14, ace 11, ten 10, king 4, queen 3. Other suits:
  ace 11, ten 10, king 4, queen 3, jack 2. The last trick is worth 10 more:
  162 points per deal. King and queen of trumps in one hand: *belote,
  rebelote*, 20 points.
- The taker's team must score more than the other team, or it is *dedans*
  and the other team scores 162. Taking every trick is *capot*: 252 points.
- The first team to 501 points wins.

## Saving

The game saves itself after every move. **Partie précédente** in the main
menu continues where you left off. The desktop version keeps the save in your
user folder (`%LOCALAPPDATA%\Belote\belote.sav` on Windows); the browser
version keeps it in the browser.

## Building from source

```
belotecore.pas   the game: rules, computer players, saving (no interface)
regles.pas       the rules text, shared by both versions
unit1 … unit7    the Lazarus windows: menu, table, bidding, results, rules
musique.pas      background music without extra packages
web/             the browser version (pas2js)
tests/           self-play tests for the engine
```

**Desktop:** open `belote.lpi` in [Lazarus](https://www.lazarus-ide.org/)
and build it. Only the LCL is needed.

**Browser:** the same `belotecore.pas` is compiled to JavaScript with
[pas2js](https://wiki.freepascal.org/pas2js); `web/belote_web.lpr` draws the
table with the original layout (1280 × 720) and images:

```sh
python3 web/build.py --pas2js /path/to/pas2js    # writes web/dist/ (needs Pillow)
```

Open `web/dist/index.html` to play locally.

**Tests:** 3,000 games played by the computer, checking every rule, the
points (162 per deal) and that saves reload exactly:

```sh
fpc -Fu. tests/selfplay.pas && ./tests/selfplay
```

**Music:** the original game played three tracks we used as students. They
aren't ours to share, so they are not in the repository or the releases. Put
any `music1.wav`, `music2.wav` or `music3.wav` next to `belote.exe` and the
menu plays them.

## What changed in 2.0

The game used to stop after one deal, and a lot of the rules didn't work.
Everything on our old to-do list is done:

- **Rules:** trumps were never applied, so they didn't count; the playable
  cards were never reset between tricks; the winner of a trick could be
  wrong when the first player won; the last trick, belote and capot were
  counted wrongly; you could name the turned-up suit again in the second
  round. The rules were rewritten in `belotecore.pas` and are tested.
- **Smarter computer players:** they take when their hand is good, pull
  trumps, play their master cards, help their partner and give away as few
  points as possible.
- **A full game to 501 points**, with a results screen after each deal and
  a new game at the end, instead of quitting.
- **Partie précédente** loads the saved game (it used to say *on a pas
  fini ça*).
- The bidding windows no longer hide their own buttons, there is a *Je
  passe* button in the second round, and the table shows who took, who deals
  and what each player says.
- The music now changes track at the right time, and no longer needs an
  extra Lazarus package.
- The repository no longer contains compiled files, backups or the 45 MB
  executable; downloads are on the releases page.
