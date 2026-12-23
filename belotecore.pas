unit BeloteCore;
{ Le moteur du jeu : les règles de la belote, les joueurs artificiels et la
  sauvegarde. Aucune dépendance à l'interface : la même unité est compilée
  par Free Pascal (version Lazarus) et par pas2js (version navigateur).

  L'interface appelle NouvellePartie, puis :
    - HumainEnchere / HumainJoue quand AttendHumain est vrai ;
    - Etape le reste du temps (un joueur artificiel joue, un pli est
      ramassé...), en laissant un petit délai entre deux appels pour que
      le joueur voie ce qui se passe.

  Joueurs : 1 = toi (en bas), 2 = Giovanni (à gauche), 3 = Paul (en face,
  ton partenaire), 4 = Martiniel (à droite). On joue dans l'ordre 1-2-3-4. }

{$mode objfpc}{$H+}

interface

const
  AUCUNE = -1;
  POINTS_CIBLE = 501;     // la partie se joue en 501 points
  COULEUR_LETTRE = 'PCTK'; // Pique, Coeur, Trèfle, Carreau (K)
  VALEUR_LETTRE = '789XVDRA'; // X = 10, V = valet, D = dame, R = roi, A = as

type
  TPhase = (phAccueil, phEnchere1, phEnchere2, phPersonne, phJeu,
            phPliFini, phDonneFinie, phPartieFinie);
  TCartes = array of Integer;

var
  Phase: TPhase;
  Mains: array[1..4] of TCartes;   // triées pour l'affichage
  Retourne: Integer;                // la carte retournée au milieu
  Talon: TCartes;                   // les 11 cartes qui restent à distribuer
  Donneur, Premier, Tour, Preneur, Atout: Integer;
  Pli: array[1..4] of Integer;      // la carte posée par chaque joueur
  Entame: Integer;                  // le joueur qui a commencé le pli
  NumPli: Integer;                  // 1..8
  GagnantPli: Integer;              // quand Phase = phPliFini
  NbPlis: array[1..2] of Integer;   // plis remportés par équipe
  PointsCartes: array[1..2] of Integer;
  Scores: array[1..2] of Integer;   // score de la partie
  NumDonne: Integer;
  JoueurBelote: Integer;            // qui a le roi et la dame d'atout (0 = personne)
  BeloteDite: Integer;              // 0, 1 (belote) ou 2 (rebelote)
  Jouees: array[0..31] of Boolean;
  Annonces: array[1..4] of string;  // la dernière chose dite par chaque joueur
  Message: string;                  // le dernier événement, pour l'interface

  // Résultat de la dernière donne
  ResPoints: array[1..2] of Integer;  // points marqués par équipe
  ResRempli, ResCapot: Boolean;
  ResTexte: string;

  // Pour les tests : le joueur 1 est aussi joué par l'ordinateur
  HumainAuto: Boolean = False;

function Couleur(c: Integer): Integer;
function Valeur(c: Integer): Integer;
function IdCarte(c: Integer): string;      // '7P', 'XC', 'VK'...
function NomCarte(c: Integer): string;     // 'valet de coeur'
function LeCarte(c: Integer): string;      // 'le valet de coeur', 'l''as de pique'
function NomCouleur(k: Integer): string;   // 'pique'...
function NomJoueur(j: Integer): string;
function NomDansPhrase(j: Integer): string;  // « toi » au lieu de « Toi »
function Equipe(j: Integer): Integer;      // 1 = toi et Paul, 2 = les autres
function Suivant(j: Integer): Integer;
function PointsCarte(c: Integer): Integer;

procedure NouvellePartie;
procedure DonneSuivante;
function AttendHumain: Boolean;
function EstLegal(j, c: Integer): Boolean;
procedure HumainEnchere(prend: Boolean; k: Integer);
function HumainJoue(index: Integer): Boolean;
function Etape: Boolean;

function SauverEtat: string;
function ChargerEtat(const s: string): Boolean;

implementation

uses SysUtils;

const
  // force d'une carte hors atout, par valeur 7 8 9 X V D R A
  FORCE_NORMALE: array[0..7] of Integer = (0, 1, 2, 6, 3, 4, 5, 7);
  FORCE_ATOUT:   array[0..7] of Integer = (0, 1, 6, 4, 7, 2, 3, 5);
  POINTS_NORMAUX: array[0..7] of Integer = (0, 0, 0, 10, 2, 3, 4, 11);
  POINTS_ATOUT:   array[0..7] of Integer = (0, 0, 14, 10, 20, 3, 4, 11);
  NOMS: array[1..4] of string = ('Toi', 'Giovanni', 'Paul', 'Martiniel');
  NOMS_VALEURS: array[0..7] of string = ('sept', 'huit', 'neuf', 'dix',
    'valet', 'dame', 'roi', 'as');
  NOMS_COULEURS: array[0..3] of string = ('pique', 'coeur', 'trèfle', 'carreau');
  SAVE_ENTETE = 'BELOTE-SAVE';
  SAVE_VERSION = 1;

{ ------------------------------------------------------------ cartes }

function Couleur(c: Integer): Integer;
begin
  Result := c div 8;
end;

function Valeur(c: Integer): Integer;
begin
  Result := c mod 8;
end;

function IdCarte(c: Integer): string;
begin
  Result := VALEUR_LETTRE[Valeur(c) + 1] + COULEUR_LETTRE[Couleur(c) + 1];
end;

function NomCouleur(k: Integer): string;
begin
  if (k >= 0) and (k <= 3) then Result := NOMS_COULEURS[k] else Result := '';
end;

function NomCarte(c: Integer): string;
begin
  Result := NOMS_VALEURS[Valeur(c)] + ' de ' + NomCouleur(Couleur(c));
end;

function LeCarte(c: Integer): string;
begin
  if Valeur(c) = 7 then Result := 'l''' + NomCarte(c) else Result := 'le ' + NomCarte(c);
end;

function NomJoueur(j: Integer): string;
begin
  if (j >= 1) and (j <= 4) then Result := NOMS[j] else Result := '';
end;

function NomDansPhrase(j: Integer): string;
begin
  if j = 1 then Result := 'toi' else Result := NomJoueur(j);
end;

function Equipe(j: Integer): Integer;
begin
  if (j = 1) or (j = 3) then Result := 1 else Result := 2;
end;

function Suivant(j: Integer): Integer;
begin
  Result := j mod 4 + 1;
end;

function Partenaire(j: Integer): Integer;
begin
  Result := Suivant(Suivant(j));
end;

function EstAtout(c: Integer): Boolean;
begin
  Result := (Atout <> AUCUNE) and (Couleur(c) = Atout);
end;

function Force(c: Integer): Integer;
begin
  if EstAtout(c) then Result := FORCE_ATOUT[Valeur(c)]
  else Result := FORCE_NORMALE[Valeur(c)];
end;

function PointsCarte(c: Integer): Integer;
begin
  if EstAtout(c) then Result := POINTS_ATOUT[Valeur(c)]
  else Result := POINTS_NORMAUX[Valeur(c)];
end;

{ ------------------------------------------------------------ mains }

procedure Ajouter(var t: TCartes; c: Integer);
begin
  SetLength(t, Length(t) + 1);
  t[High(t)] := c;
end;

procedure Retirer(var t: TCartes; index: Integer);
var
  i: Integer;
begin
  for i := index to High(t) - 1 do t[i] := t[i + 1];
  SetLength(t, Length(t) - 1);
end;

function Contient(const t: TCartes; c: Integer): Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := 0 to High(t) do
    if t[i] = c then Exit(True);
end;

// Ordre d'affichage : l'atout d'abord, puis les couleurs en alternant
// noir et rouge ; dans chaque couleur, de la plus forte à la plus faible.
function CleTri(c: Integer): Integer;
var
  depart: Integer;
begin
  if Atout <> AUCUNE then depart := Atout else depart := 0;
  Result := ((Couleur(c) - depart + 4) mod 4) * 100 + (50 - Force(c));
end;

procedure TrierMain(var t: TCartes);
var
  i, j, x: Integer;
begin
  for i := 1 to High(t) do
  begin
    x := t[i];
    j := i - 1;
    while (j >= 0) and (CleTri(t[j]) > CleTri(x)) do
    begin
      t[j + 1] := t[j];
      Dec(j);
    end;
    t[j + 1] := x;
  end;
end;

procedure TrierToutes;
var
  j: Integer;
begin
  for j := 1 to 4 do TrierMain(Mains[j]);
end;

{ ------------------------------------------------------------ distribution }

procedure ViderPli;
var
  j: Integer;
begin
  for j := 1 to 4 do Pli[j] := AUCUNE;
end;

procedure NouvelleDonne;
var
  paquet: array[0..31] of Integer;
  i, k, x, j, n, tour_dist: Integer;
begin
  Inc(NumDonne);
  for i := 0 to 31 do paquet[i] := i;
  for i := 31 downto 1 do   // mélange de Fisher-Yates
  begin
    k := Random(i + 1);
    x := paquet[i]; paquet[i] := paquet[k]; paquet[k] := x;
  end;

  for j := 1 to 4 do
  begin
    SetLength(Mains[j], 0);
    Annonces[j] := '';
  end;
  // 3 cartes puis 2 cartes à chacun, en commençant à gauche du donneur
  n := 0;
  for tour_dist := 1 to 2 do
  begin
    j := Suivant(Donneur);
    for i := 1 to 4 do
    begin
      for k := 1 to 4 - tour_dist do
      begin
        Ajouter(Mains[j], paquet[n]);
        Inc(n);
      end;
      j := Suivant(j);
    end;
  end;
  Retourne := paquet[n];
  Inc(n);
  SetLength(Talon, 0);
  while n <= 31 do
  begin
    Ajouter(Talon, paquet[n]);
    Inc(n);
  end;

  Atout := AUCUNE;
  Preneur := 0;
  JoueurBelote := 0;
  BeloteDite := 0;
  NumPli := 0;
  GagnantPli := 0;
  for i := 0 to 31 do Jouees[i] := False;
  for i := 1 to 2 do
  begin
    NbPlis[i] := 0;
    PointsCartes[i] := 0;
  end;
  ViderPli;
  TrierToutes;
  Premier := Suivant(Donneur);
  Tour := Premier;
  Entame := Premier;
  Phase := phEnchere1;
  Message := NomJoueur(Donneur) + ' distribue. Carte retournée : ' +
             NomCarte(Retourne) + '.';
  if Donneur = 1 then Message := 'Tu distribues. Carte retournée : ' +
             NomCarte(Retourne) + '.';
end;

procedure NouvellePartie;
begin
  Scores[1] := 0;
  Scores[2] := 0;
  NumDonne := 0;
  Donneur := Random(4) + 1;
  NouvelleDonne;
end;

procedure DonneSuivante;
begin
  if Phase = phPartieFinie then
    NouvellePartie
  else
  begin
    Donneur := Suivant(Donneur);
    NouvelleDonne;
  end;
end;

// Le preneur reçoit la carte retournée et 2 cartes, les autres 3 cartes.
procedure Prise(j, k: Integer);
var
  p, i, n, nb: Integer;
begin
  Preneur := j;
  Atout := k;
  n := 0;
  p := Premier;
  for i := 1 to 4 do
  begin
    if p = Preneur then
    begin
      Ajouter(Mains[p], Retourne);
      nb := 2;
    end
    else
      nb := 3;
    while nb > 0 do
    begin
      Ajouter(Mains[p], Talon[n]);
      Inc(n);
      Dec(nb);
    end;
    p := Suivant(p);
  end;
  SetLength(Talon, 0);
  TrierToutes;

  // belote : le roi et la dame d'atout dans la même main
  for p := 1 to 4 do
    if Contient(Mains[p], Atout * 8 + 5) and Contient(Mains[p], Atout * 8 + 6) then
      JoueurBelote := p;

  for p := 1 to 4 do
    if p <> j then Annonces[p] := '';
  if j = 1 then
    Message := 'Tu prends à ' + NomCouleur(k) + '.'
  else
    Message := NomJoueur(j) + ' prend à ' + NomCouleur(k) + '.';
  Phase := phJeu;
  NumPli := 1;
  Tour := Premier;
  Entame := Premier;
  ViderPli;
end;

{ ------------------------------------------------------------ règles }

function NbCartesPli: Integer;
var
  j: Integer;
begin
  Result := 0;
  for j := 1 to 4 do
    if Pli[j] <> AUCUNE then Inc(Result);
end;

// c bat-elle d, sachant la couleur demandée ?
function Bat(c, d, demandee: Integer): Boolean;
begin
  if EstAtout(c) <> EstAtout(d) then Exit(EstAtout(c));
  if Couleur(c) <> Couleur(d) then Exit(Couleur(c) = demandee);
  Result := Force(c) > Force(d);
end;

// Le joueur qui remporte le pli pour l'instant
function Maitre: Integer;
var
  j, demandee: Integer;
begin
  Result := Entame;
  if Pli[Entame] = AUCUNE then Exit;
  demandee := Couleur(Pli[Entame]);
  j := Suivant(Entame);
  while j <> Entame do
  begin
    if (Pli[j] <> AUCUNE) and Bat(Pli[j], Pli[Result], demandee) then Result := j;
    j := Suivant(j);
  end;
end;

function PlusFortAtoutDuPli: Integer;
var
  j: Integer;
begin
  Result := AUCUNE;
  for j := 1 to 4 do
    if (Pli[j] <> AUCUNE) and EstAtout(Pli[j]) then
      if (Result = AUCUNE) or (Force(Pli[j]) > Force(Result)) then Result := Pli[j];
end;

{ Les règles officielles :
  - on doit fournir la couleur demandée ;
  - à l'atout, on doit monter (jouer plus fort) si on peut ;
  - si on n'a pas la couleur et que son partenaire n'est pas maître, on doit
    couper, et surcouper si un adversaire a déjà coupé ; si on ne peut pas
    surcouper, on joue quand même atout ;
  - si le partenaire est maître, on joue ce qu'on veut. }
function EstLegal(j, c: Integer): Boolean;
var
  main: TCartes;
  i, demandee, fort: Integer;
  aCouleur, aAtout, peutMonter: Boolean;
begin
  main := Mains[j];
  if not Contient(main, c) then Exit(False);
  if Pli[Entame] = AUCUNE then Exit(True);   // on entame : tout est permis
  demandee := Couleur(Pli[Entame]);
  fort := PlusFortAtoutDuPli;

  aCouleur := False;
  aAtout := False;
  peutMonter := False;
  for i := 0 to High(main) do
  begin
    if Couleur(main[i]) = demandee then aCouleur := True;
    if EstAtout(main[i]) then
    begin
      aAtout := True;
      if (fort = AUCUNE) or (Force(main[i]) > Force(fort)) then peutMonter := True;
    end;
  end;

  if aCouleur then
  begin
    if Couleur(c) <> demandee then Exit(False);
    if (demandee = Atout) and peutMonter then
      Exit((fort = AUCUNE) or (Force(c) > Force(fort)));
    Exit(True);
  end;

  if Maitre = Partenaire(j) then Exit(True);
  if not aAtout then Exit(True);
  if not EstAtout(c) then Exit(False);
  if peutMonter then Exit((fort = AUCUNE) or (Force(c) > Force(fort)));
  Result := True;
end;

function AttendHumain: Boolean;
begin
  Result := not HumainAuto and (Tour = 1) and (Phase in [phEnchere1, phEnchere2, phJeu]);
end;

{ ------------------------------------------------------------ enchères }

procedure Passer(j: Integer);
begin
  Annonces[j] := 'Je passe';
  if j = 1 then Message := 'Tu passes.'
  else Message := NomJoueur(j) + ' passe.';
  Tour := Suivant(j);
  if Tour = Premier then
  begin
    if Phase = phEnchere1 then
    begin
      Phase := phEnchere2;
      Message := 'Personne ne prend à ' + NomCouleur(Couleur(Retourne)) +
                 '. Deuxième tour : on peut choisir une autre couleur.';
    end
    else
    begin
      Phase := phPersonne;
      Message := 'Personne n''a pris : on redistribue.';
    end;
  end;
end;

procedure Encherir(j: Integer; prend: Boolean; k: Integer);
begin
  if Phase = phEnchere1 then k := Couleur(Retourne);
  // au deuxième tour, on ne peut pas reprendre la couleur retournée
  if prend and ((k < 0) or (k > 3) or
     ((Phase = phEnchere2) and (k = Couleur(Retourne)))) then prend := False;
  if prend then
  begin
    if Phase = phEnchere1 then Annonces[j] := 'Je prends'
    else Annonces[j] := 'À ' + NomCouleur(k);
    Prise(j, k);
  end
  else
    Passer(j);
end;

procedure HumainEnchere(prend: Boolean; k: Integer);
begin
  if (Tour = 1) and (Phase in [phEnchere1, phEnchere2]) then Encherir(1, prend, k);
end;

{ Evaluation d'une main pour un atout donné (inspirée de la version
  d'origine : le valet et le neuf comptent beaucoup, puis l'as et le dix). }
function EvaluerMain(j, k: Integer; avecRetourne: Boolean): Integer;
const
  POIDS_ATOUT: array[0..7] of Integer = (3, 3, 9, 5, 12, 4, 4, 6);
var
  i, c, n, nbAtouts: Integer;
  cartes: TCartes;
begin
  cartes := Copy(Mains[j]);
  if avecRetourne then Ajouter(cartes, Retourne);
  Result := 0;
  nbAtouts := 0;
  for i := 0 to High(cartes) do
  begin
    c := cartes[i];
    if Couleur(c) = k then
    begin
      Inc(Result, POIDS_ATOUT[Valeur(c)]);
      Inc(nbAtouts);
    end
    else if Valeur(c) = 7 then Inc(Result, 5)          // as
    else if Valeur(c) = 3 then                           // dix, mieux avec l'as
    begin
      n := Couleur(c) * 8 + 7;
      if Contient(cartes, n) then Inc(Result, 3) else Inc(Result, 1);
    end;
  end;
  if nbAtouts >= 3 then Inc(Result, 4);
  if nbAtouts <= 1 then Dec(Result, 6);
end;

const
  SEUIL_PRISE = 23;

procedure IAEnchere(j: Integer);
var
  k, meilleur, note, noteMax: Integer;
begin
  if Phase = phEnchere1 then
    Encherir(j, EvaluerMain(j, Couleur(Retourne), True) >= SEUIL_PRISE, AUCUNE)
  else
  begin
    meilleur := AUCUNE;
    noteMax := -1000;
    for k := 0 to 3 do
      if k <> Couleur(Retourne) then
      begin
        note := EvaluerMain(j, k, True);
        if note > noteMax then
        begin
          noteMax := note;
          meilleur := k;
        end;
      end;
    Encherir(j, noteMax >= SEUIL_PRISE + 2, meilleur);
  end;
end;

{ ------------------------------------------------------------ jeu }

procedure PoserCarte(j, index: Integer);
var
  c: Integer;
begin
  c := Mains[j][index];
  Retirer(Mains[j], index);
  Pli[j] := c;
  Jouees[c] := True;
  Annonces[j] := '';
  if j = 1 then Message := 'Tu joues ' + LeCarte(c) + '.'
  else Message := NomJoueur(j) + ' joue ' + LeCarte(c) + '.';
  // belote et rebelote, annoncées quand on pose le roi ou la dame d'atout
  if (j = JoueurBelote) and EstAtout(c) and ((Valeur(c) = 5) or (Valeur(c) = 6)) then
  begin
    Inc(BeloteDite);
    if BeloteDite = 1 then Annonces[j] := 'Belote !' else Annonces[j] := 'Rebelote !';
    Message := Message + ' ' + Annonces[j];
  end;
  if NbCartesPli = 4 then
  begin
    GagnantPli := Maitre;
    Phase := phPliFini;
    if GagnantPli = 1 then Message := Message + ' Tu remportes le pli.'
    else Message := Message + ' ' + NomJoueur(GagnantPli) + ' remporte le pli.';
  end
  else
    Tour := Suivant(j);
end;

function HumainJoue(index: Integer): Boolean;
begin
  Result := False;
  if (Phase <> phJeu) or (Tour <> 1) then Exit;
  if (index < 0) or (index > High(Mains[1])) then Exit;
  if not EstLegal(1, Mains[1][index]) then
  begin
    Message := 'Tu ne peux pas jouer cette carte.';
    Exit;
  end;
  PoserCarte(1, index);
  Result := True;
end;

// Une carte est maîtresse si toutes les cartes plus fortes de sa couleur
// sont déjà tombées ou sont dans la main du joueur.
function EstMaitresse(j, c: Integer): Boolean;
var
  d: Integer;
begin
  Result := True;
  for d := Couleur(c) * 8 to Couleur(c) * 8 + 7 do
    if (Force(d) > Force(c)) and not Jouees[d] and not Contient(Mains[j], d) then
      Exit(False);
end;

function AtoutsDehors(j: Integer): Integer;
var
  d: Integer;
begin
  Result := 0;
  if Atout = AUCUNE then Exit;
  for d := Atout * 8 to Atout * 8 + 7 do
    if not Jouees[d] and not Contient(Mains[j], d) then Inc(Result);
end;

function IAChoisir(j: Integer): Integer;
var
  main: TCartes;
  legaux: TCartes;
  i, k, c, meilleur, note, noteMax, maitreJ: Integer;
  demandee, nbCouleur: Integer;
  dernier: Boolean;
begin
  main := Mains[j];
  SetLength(legaux, 0);
  for i := 0 to High(main) do
    if EstLegal(j, main[i]) then Ajouter(legaux, i);
  if Length(legaux) = 1 then Exit(legaux[0]);

  meilleur := legaux[0];
  noteMax := -100000;

  if Pli[Entame] = AUCUNE then
  begin
    // on entame : l'équipe du preneur fait tomber les atouts avec un atout
    // maître, sinon on joue une carte maîtresse, sinon une petite carte
    for i := 0 to High(legaux) do
    begin
      c := main[legaux[i]];
      if EstAtout(c) then
      begin
        if (Equipe(j) = Equipe(Preneur)) and (AtoutsDehors(j) > 0) and EstMaitresse(j, c) then
          note := 1000 + Force(c)
        else
          note := -200 - Force(c);
      end
      else if EstMaitresse(j, c) then
        note := 500 + PointsCarte(c)
      else
      begin
        nbCouleur := 0;
        for k := 0 to High(main) do
          if Couleur(main[k]) = Couleur(c) then Inc(nbCouleur);
        note := nbCouleur * 5 - PointsCarte(c) * 3 - Force(c);
      end;
      if note > noteMax then
      begin
        noteMax := note;
        meilleur := legaux[i];
      end;
    end;
    Exit(meilleur);
  end;

  demandee := Couleur(Pli[Entame]);
  maitreJ := Maitre;
  dernier := NbCartesPli = 3;

  for i := 0 to High(legaux) do
  begin
    c := main[legaux[i]];
    if Equipe(maitreJ) = Equipe(j) then
    begin
      // le partenaire gagne : on le charge s'il est sûr de garder le pli
      if dernier or EstMaitresse(maitreJ, Pli[maitreJ]) then
      begin
        if EstAtout(c) then note := -Force(c) else note := PointsCarte(c) * 10 - Force(c);
      end
      else if EstAtout(c) then note := -100 - Force(c)
      else note := -PointsCarte(c) * 10 - Force(c);
    end
    else if Bat(c, Pli[maitreJ], demandee) then
    begin
      // on peut gagner le pli
      if dernier then
        note := 1000 + PointsCarte(c) * 5 - Force(c)
      else if EstMaitresse(j, c) then
        note := 1000 + Force(c)
      else
        note := 600 - Force(c);
      if EstAtout(c) and not EstAtout(Pli[maitreJ]) and not dernier then
        note := note - 10;
    end
    else
    begin
      // on perd le pli : on donne le moins de points possible
      if EstAtout(c) then note := -50 - Force(c) * 2
      else note := -PointsCarte(c) * 10 - Force(c);
    end;
    if note > noteMax then
    begin
      noteMax := note;
      meilleur := legaux[i];
    end;
  end;
  Result := meilleur;
end;

procedure FinDonne;
var
  att, def, e: Integer;
  total, belote: array[1..2] of Integer;
begin
  att := Equipe(Preneur);   // l'équipe qui a pris
  def := 3 - att;           // la défense
  for e := 1 to 2 do
  begin
    total[e] := PointsCartes[e];
    belote[e] := 0;
  end;
  if JoueurBelote <> 0 then belote[Equipe(JoueurBelote)] := 20;  // toujours acquise

  // capot : une équipe fait tous les plis et marque 252 au lieu de 162
  ResCapot := (NbPlis[att] = 8) or (NbPlis[def] = 8);
  for e := 1 to 2 do
    if NbPlis[e] = 8 then
    begin
      total[e] := 252;
      total[3 - e] := 0;
    end;

  // le contrat est rempli si l'attaque fait plus de points que la défense
  ResRempli := total[att] + belote[att] > total[def] + belote[def];
  if ResRempli then
  begin
    ResPoints[att] := total[att] + belote[att];
    ResPoints[def] := total[def] + belote[def];
  end
  else
  begin
    // dedans : la défense marque tous les points
    if total[def] = 252 then ResPoints[def] := 252 + belote[def]
    else ResPoints[def] := 162 + belote[def];
    ResPoints[att] := belote[att];
  end;

  if Preneur = 1 then ResTexte := 'Toi et Paul'
  else if Preneur = 3 then ResTexte := 'Paul et toi'
  else ResTexte := NomJoueur(Preneur) + ' et ' + NomJoueur(Partenaire(Preneur));
  if ResRempli then
  begin
    if ResCapot then ResTexte := ResTexte + ' font capot !'
    else ResTexte := ResTexte + ' ont rempli le contrat.';
  end
  else if ResCapot then ResTexte := ResTexte + ' sont capot !'
  else ResTexte := ResTexte + ' sont dedans !';

  for e := 1 to 2 do Inc(Scores[e], ResPoints[e]);
  Message := ResTexte;
  // la partie se termine à 501 points ; en cas d'égalité, on rejoue une donne
  if ((Scores[1] >= POINTS_CIBLE) or (Scores[2] >= POINTS_CIBLE)) and
     (Scores[1] <> Scores[2]) then
    Phase := phPartieFinie
  else
    Phase := phDonneFinie;
end;

procedure RamasserPli;
var
  e, j: Integer;
begin
  e := Equipe(GagnantPli);
  Inc(NbPlis[e]);
  for j := 1 to 4 do Inc(PointsCartes[e], PointsCarte(Pli[j]));
  if NumPli = 8 then
  begin
    Inc(PointsCartes[e], 10);   // dix de der
    FinDonne;
    Exit;
  end;
  Inc(NumPli);
  ViderPli;
  for j := 1 to 4 do Annonces[j] := '';
  Entame := GagnantPli;
  Tour := GagnantPli;
  Phase := phJeu;
  Message := '';
end;

function Etape: Boolean;
begin
  Result := True;
  case Phase of
    phPersonne:
      begin
        Donneur := Suivant(Donneur);
        NouvelleDonne;
      end;
    phPliFini:
      RamasserPli;
    phEnchere1, phEnchere2:
      if not AttendHumain then IAEnchere(Tour) else Result := False;
    phJeu:
      if not AttendHumain then PoserCarte(Tour, IAChoisir(Tour)) else Result := False;
  else
    Result := False;
  end;
end;

{ ------------------------------------------------------------ sauvegarde }

procedure Ecrire(var s: string; n: Integer);
begin
  s := s + ' ' + IntToStr(n);
end;

procedure EcrireCartes(var s: string; const t: TCartes);
var
  i: Integer;
begin
  Ecrire(s, Length(t));
  for i := 0 to High(t) do Ecrire(s, t[i]);
end;

function SauverEtat: string;
var
  j: Integer;
begin
  Result := SAVE_ENTETE;
  Ecrire(Result, SAVE_VERSION);
  Ecrire(Result, Ord(Phase));
  for j := 1 to 4 do EcrireCartes(Result, Mains[j]);
  Ecrire(Result, Retourne);
  EcrireCartes(Result, Talon);
  Ecrire(Result, Donneur); Ecrire(Result, Premier); Ecrire(Result, Tour);
  Ecrire(Result, Preneur); Ecrire(Result, Atout);
  for j := 1 to 4 do Ecrire(Result, Pli[j]);
  Ecrire(Result, Entame); Ecrire(Result, NumPli); Ecrire(Result, GagnantPli);
  for j := 1 to 2 do
  begin
    Ecrire(Result, NbPlis[j]);
    Ecrire(Result, PointsCartes[j]);
    Ecrire(Result, Scores[j]);
    Ecrire(Result, ResPoints[j]);
  end;
  Ecrire(Result, NumDonne); Ecrire(Result, JoueurBelote); Ecrire(Result, BeloteDite);
  Ecrire(Result, Ord(ResRempli)); Ecrire(Result, Ord(ResCapot));
end;

function ChargerEtat(const s: string): Boolean;
var
  mots: array of string;
  pos_: Integer;
  ok: Boolean;

  procedure Decouper;
  var
    i: Integer;
    mot: string;
  begin
    SetLength(mots, 0);
    mot := '';
    for i := 1 to Length(s) do
      if (s[i] = ' ') or (s[i] = #10) or (s[i] = #13) or (s[i] = #9) then
      begin
        if mot <> '' then
        begin
          SetLength(mots, Length(mots) + 1);
          mots[High(mots)] := mot;
          mot := '';
        end;
      end
      else
        mot := mot + s[i];
    if mot <> '' then
    begin
      SetLength(mots, Length(mots) + 1);
      mots[High(mots)] := mot;
    end;
  end;

  function Lire(mini, maxi: Integer): Integer;
  var
    code: Integer;
  begin
    Result := mini;
    if not ok then Exit;
    if pos_ > High(mots) then
    begin
      ok := False;
      Exit;
    end;
    Val(mots[pos_], Result, code);
    Inc(pos_);
    if (code <> 0) or (Result < mini) or (Result > maxi) then
    begin
      ok := False;
      Result := mini;
    end;
  end;

  procedure LireCartes(var t: TCartes; maxi: Integer);
  var
    n, i: Integer;
  begin
    n := Lire(0, maxi);
    SetLength(t, n);
    for i := 0 to n - 1 do t[i] := Lire(0, 31);
  end;

var
  m: array[1..4] of TCartes;
  talon_, vus: TCartes;
  p: array[1..4] of Integer;
  nbp, pts, sc, rp: array[1..2] of Integer;
  ph, ret, don, prem, tou, pren, atou, ent, npli, gpli, ndon, jbel, bdite,
    rrem, rcap, j, i: Integer;
  dejaVue: array[0..31] of Boolean;
begin
  Result := False;
  Decouper;
  pos_ := 0;
  ok := (Length(mots) > 2) and (mots[0] = SAVE_ENTETE);
  if not ok then Exit;
  pos_ := 1;
  if Lire(SAVE_VERSION, SAVE_VERSION) <> SAVE_VERSION then Exit;
  ph := Lire(0, Ord(High(TPhase)));
  for j := 1 to 4 do LireCartes(m[j], 8);
  ret := Lire(0, 31);
  LireCartes(talon_, 11);
  don := Lire(1, 4); prem := Lire(1, 4); tou := Lire(1, 4);
  pren := Lire(0, 4); atou := Lire(AUCUNE, 3);
  for j := 1 to 4 do p[j] := Lire(AUCUNE, 31);
  ent := Lire(1, 4); npli := Lire(0, 8); gpli := Lire(0, 4);
  for j := 1 to 2 do
  begin
    nbp[j] := Lire(0, 8);
    pts[j] := Lire(0, 162);
    sc[j] := Lire(0, 100000);
    rp[j] := Lire(0, 272);
  end;
  ndon := Lire(0, 100000); jbel := Lire(0, 4); bdite := Lire(0, 2);
  rrem := Lire(0, 1); rcap := Lire(0, 1);
  if not ok then Exit;
  if TPhase(ph) in [phAccueil] then Exit;

  // aucune carte en double
  for i := 0 to 31 do dejaVue[i] := False;
  SetLength(vus, 0);
  for j := 1 to 4 do
    for i := 0 to High(m[j]) do Ajouter(vus, m[j][i]);
  for i := 0 to High(talon_) do Ajouter(vus, talon_[i]);
  for j := 1 to 4 do
    if p[j] <> AUCUNE then Ajouter(vus, p[j]);
  for i := 0 to High(vus) do
  begin
    if dejaVue[vus[i]] then Exit;
    dejaVue[vus[i]] := True;
  end;

  Phase := TPhase(ph);
  for j := 1 to 4 do Mains[j] := m[j];
  Retourne := ret;
  Talon := talon_;
  Donneur := don; Premier := prem; Tour := tou; Preneur := pren; Atout := atou;
  for j := 1 to 4 do
  begin
    Pli[j] := p[j];
    Annonces[j] := '';
  end;
  Entame := ent; NumPli := npli; GagnantPli := gpli;
  for j := 1 to 2 do
  begin
    NbPlis[j] := nbp[j];
    PointsCartes[j] := pts[j];
    Scores[j] := sc[j];
    ResPoints[j] := rp[j];
  end;
  NumDonne := ndon; JoueurBelote := jbel; BeloteDite := bdite;
  ResRempli := rrem = 1; ResCapot := rcap = 1;
  // les cartes jouées : toutes celles qui ne sont plus en main ni au talon,
  // sauf la carte retournée tant que personne n'a pris
  for i := 0 to 31 do Jouees[i] := not dejaVue[i];
  for j := 1 to 4 do
    if p[j] <> AUCUNE then Jouees[p[j]] := True;
  if Phase in [phEnchere1, phEnchere2, phPersonne] then Jouees[Retourne] := False;
  Message := 'Partie reprise.';
  Result := True;
end;

initialization
  {$IFNDEF PAS2JS} Randomize; {$ENDIF}  // pas2js : Random utilise déjà Math.random
  Phase := phAccueil;
  Atout := AUCUNE;
  Retourne := 0;
  Donneur := 1;
  Premier := 2;
  Tour := 2;
  Entame := 2;
end.
