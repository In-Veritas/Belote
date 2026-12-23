program BeloteWeb;
{ La version navigateur de la Belote, compilée avec pas2js.
  Les règles et les joueurs artificiels viennent de belotecore.pas, la même
  unité que la version Lazarus ; ce programme ne fait que l'affichage, en
  reprenant la disposition des fenêtres d'origine (1280 × 720). }
{$mode objfpc}{$H+}

uses
  JS, Web, SysUtils, BeloteCore, Regles;

const
  CLE_SAUVEGARDE = 'belote.sav';
  DELAI_IA = 800;
  DELAI_PLI = 1500;
  DELAI_REDONNE = 2200;
  LARGEUR = 1280;
  HAUTEUR = 720;
  IMG = 'img/';

  // la disposition de la fenêtre principale d'origine (unit2.lfm)
  MAIN_X0 = 104;   MAIN_Y = 528;   MAIN_PAS = 136;  CARTE_L = 114; CARTE_H = 166;
  PLI_L = 80;      PLI_H = 116;
  PLI_X: array[1..4] of Integer = (588, 500, 588, 676);
  PLI_Y: array[1..4] of Integer = (362, 266, 186, 266);
  BULLE_X: array[1..4] of Integer = (104, 206, 694, 930);
  BULLE_Y: array[1..4] of Integer = (476, 280, 56, 280);

var
  Cadre, Scene: TJSHTMLElement;
  SurTable: Boolean = False;
  AttenteTapis: Boolean = False;  // « Cliquez sur le tapis pour commencer »
  ReglesOuvertes: Boolean = False;
  Minuteur: NativeInt = 0;

{ ------------------------------------------------------------ outils }

function Px(x, y, w, h: Integer): string;
begin
  Result := Format('left:%dpx;top:%dpx;width:%dpx;height:%dpx', [x, y, w, h]);
end;

function Echapper(const s: string): string;
begin
  Result := StringReplace(s, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '&quot;', [rfReplaceAll]);
end;

function ImageCarte(c: Integer): string;
begin
  Result := IMG + 'cartes/' + IdCarte(c) + '.webp';
end;

function ImageCouleur(k: Integer): string;
const
  FICHIERS: array[0..3] of string = ('piq', 'coeur', 'trefl', 'carreau');
begin
  Result := IMG + FICHIERS[k] + '.webp';
end;

function Sauvegarde: string;
var
  v: JSValue;
begin
  Result := '';
  try
    v := window.localStorage.getItem(CLE_SAUVEGARDE);
    if not (isNull(v) or isUndefined(v)) then Result := String(v);
  except
    Result := '';
  end;
end;

procedure Sauver;
begin
  try
    if Phase = phPartieFinie then
      window.localStorage.removeItem(CLE_SAUVEGARDE)
    else if Phase <> phAccueil then
      window.localStorage.setItem(CLE_SAUVEGARDE, SauverEtat);
  except
    // stockage indisponible (navigation privée...) : on joue sans sauvegarde
  end;
end;

{ ------------------------------------------------------------ affichage }

function HtmlRegles: string;
var
  paragraphes: TStringArray;
  i: Integer;
  p: string;
begin
  Result := '<div class="bl-regles" role="dialog" aria-label="Règles du jeu">' +
    '<div class="bl-regles-texte"><h2>Règles de la belote</h2>';
  paragraphes := TJSString(TEXTE_REGLES).split(#10#10);
  for i := 0 to High(paragraphes) do
  begin
    p := Echapper(paragraphes[i]);
    p := StringReplace(p, #10, '<br>', [rfReplaceAll]);
    if (i > 0) and (Pos('<br>', p) > 0) then
      p := '<b>' + StringReplace(p, '<br>', '</b><br>', []);
    Result := Result + '<p>' + p + '</p>';
  end;
  Result := Result + '</div><button class="bl-bouton" data-act="fermer-regles">Fermer</button></div>';
end;

function BoutonsHaut: string;
begin
  Result := '<div class="bl-barre">' +
    '<button class="bl-petit" data-act="regles">Règles du jeu</button>';
  if SurTable then
    Result := Result + '<button class="bl-petit" data-act="menu">Menu</button>';
  Result := Result + '</div>';
end;

procedure AfficherMenu;
var
  h: string;
  dispo: Boolean;
begin
  dispo := Sauvegarde <> '';
  h := '<img class="bl-fond" src="' + IMG + 'mainmenu.webp" alt="">' +
    '<h1 class="bl-cache">Belote</h1>' +
    '<button class="bl-zone" data-act="nouveau" style="' + Px(56, 552, 354, 144) +
    '" aria-label="Nouveau jeu"></button>';
  if dispo then
    h := h + '<button class="bl-zone" data-act="reprendre" style="' + Px(872, 544, 360, 154) +
      '" aria-label="Partie précédente"></button>'
  else
    h := h + '<div class="bl-zone bl-indispo" style="' + Px(872, 544, 360, 154) +
      '" title="Aucune partie en cours" aria-label="Partie précédente : aucune partie en cours"></div>';
  h := h + BoutonsHaut;
  if ReglesOuvertes then h := h + HtmlRegles;
  Scene.innerHTML := h;
end;

function Avatar(j, x, y: Integer; const fichier: string; lx, ly: Integer): string;
var
  cls: string;
begin
  cls := 'bl-avatar';
  if (Tour = j) and (Phase in [phEnchere1, phEnchere2, phJeu]) then cls := cls + ' bl-actif';
  Result := '<img class="' + cls + '" src="' + IMG + fichier + '" alt="' + NomJoueur(j) +
    '" style="' + Px(x, y, 100, 100) + '">' +
    '<div class="bl-nom" style="left:' + IntToStr(lx) + 'px;top:' + IntToStr(ly) + 'px">' +
    NomJoueur(j);
  if Donneur = j then Result := Result + ' <span class="bl-donneur" title="Donneur">D</span>';
  Result := Result + '</div>';
end;

function HtmlCarte(c, x, y, w, h: Integer; const cls: string): string;
begin
  Result := '<img class="bl-carte ' + cls + '" src="' + ImageCarte(c) + '" alt="' +
    NomCarte(c) + '" style="' + Px(x, y, w, h) + '">';
end;

function HtmlResultat: string;
var
  gagne: Boolean;
  titre, fond: string;
begin
  // l'image « gagné » quand ton équipe remporte la donne
  gagne := (Equipe(Preneur) = 1) = ResRempli;
  if gagne then fond := 'gagne.webp' else fond := 'dedans.webp';
  Result := '<div class="bl-resultat" role="dialog" aria-label="Résultat de la donne" style="' +
    Px(390, 110, 500, 500) + '">' +
    '<img class="bl-fond" src="' + IMG + fond + '" alt="">' +
    '<div class="bl-resultat-texte">' +
    '<p class="bl-res-titre' + Copy(' bl-bon', 1, 7 * Ord(gagne)) + '">' + Echapper(ResTexte) + '</p>' +
    '<p class="bl-points">Points : ' + IntToStr(ResPoints[1]) + ' pour nous, ' +
    IntToStr(ResPoints[2]) + ' pour eux</p>';
  if JoueurBelote <> 0 then
    Result := Result + '<p>Belote et rebelote pour ' + NomDansPhrase(JoueurBelote) + ' (+20)</p>';
  Result := Result + '<p class="bl-total">Score : nous ' + IntToStr(Scores[1]) +
    ' · eux ' + IntToStr(Scores[2]) + '</p>';
  if Phase = phPartieFinie then
  begin
    if Scores[1] > Scores[2] then titre := 'Toi et Paul gagnez la partie !'
    else titre := 'Giovanni et Martiniel gagnent la partie.';
    Result := Result + '<p class="bl-res-titre">' + titre + '</p>' +
      '<button class="bl-bouton" data-act="suivant">Nouvelle partie</button>';
  end
  else
    Result := Result + '<button class="bl-bouton" data-act="suivant">Donne suivante</button>';
  Result := Result + '</div></div>';
end;

function HtmlEnchere: string;
const
  // les zones des couleurs sur deux.png : pique, coeur, trèfle, carreau
  ZX: array[0..3] of Integer = (168, 24, 32, 168);
  ZY: array[0..3] of Integer = (32, 160, 32, 160);
var
  k: Integer;
  x0, y0: Integer;
begin
  x0 := 488; y0 := 178;
  if Phase = phEnchere1 then
  begin
    Result := '<div class="bl-dialogue" role="dialog" aria-label="Premier tour" style="' +
      Px(x0, y0, 300, 300) + '">' +
      '<img class="bl-fond" src="' + IMG + 'une.webp" alt="">' +
      HtmlCarte(Retourne, 8, 48, 148, 202, '') +
      '<button class="bl-zone" data-act="prendre" style="' + Px(186, 40, 104, 92) +
      '" aria-label="Je prends"></button>' +
      '<button class="bl-zone" data-act="passer" style="' + Px(186, 158, 104, 92) +
      '" aria-label="Je passe"></button></div>';
  end
  else
  begin
    Result := '<div class="bl-dialogue" role="dialog" aria-label="Deuxième tour" style="' +
      Px(x0, y0, 300, 300) + '">' +
      '<img class="bl-fond" src="' + IMG + 'deux.webp" alt="">';
    for k := 0 to 3 do
      if k = Couleur(Retourne) then
        Result := Result + '<div class="bl-zone bl-indispo" style="' + Px(ZX[k], ZY[k], 104, 106) +
          '" title="Impossible"><span>Impossible</span></div>'
      else
        Result := Result + '<button class="bl-zone" data-act="couleur" data-k="' + IntToStr(k) +
          '" style="' + Px(ZX[k], ZY[k], 104, 106) + '" aria-label="À ' + NomCouleur(k) +
          '"></button>';
    Result := Result + '<button class="bl-bouton bl-passe" data-act="passer">Je passe</button></div>';
  end;
end;

function NbCartesJouees: Integer;
var
  j: Integer;
begin
  Result := 0;
  for j := 1 to 4 do
    if Pli[j] <> AUCUNE then Inc(Result);
end;

procedure AfficherTable;
var
  h, cls, texte: string;
  j, i, n, x0, c: Integer;
  monTour: Boolean;
begin
  h := '<img class="bl-fond" src="' + IMG + 'background.webp" alt="">' +
    '<img class="bl-tapis" src="' + IMG + 'tapis.webp" alt="" style="' + Px(288, 160, 700, 350) + '">';
  if AttenteTapis then
    h := h + '<button class="bl-zone bl-depart" data-act="tapis" style="' + Px(288, 160, 700, 350) +
      '"><span>Clique sur le tapis pour commencer</span></button>';

  h := h + Avatar(2, 96, 264, 'Giovanni.webp', 104, 368) +
    Avatar(3, 584, 24, 'paul.webp', 616, 128) +
    Avatar(4, 1088, 264, 'maritinel.webp', 1098, 368);
  if Donneur = 1 then
    h := h + '<div class="bl-nom" style="left:24px;top:690px">Toi <span class="bl-donneur" title="Donneur">D</span></div>';

  // informations : score, pli, atout, preneur
  h := h + '<div class="bl-info" style="left:24px;top:56px">Nous ' + IntToStr(Scores[1]) +
    ' · Eux ' + IntToStr(Scores[2]) + '<small> / 501</small></div>';
  if NumPli > 0 then
    h := h + '<div class="bl-info" style="left:24px;top:92px">Pli : ' + IntToStr(NumPli) + '/8</div>'
  else
    h := h + '<div class="bl-info" style="left:24px;top:92px">Donne ' + IntToStr(NumDonne) + '</div>';
  if Atout <> AUCUNE then
    h := h + '<div class="bl-info" style="left:1060px;top:24px">Atout :</div>' +
      '<img class="bl-icone" src="' + ImageCouleur(Atout) + '" alt="' + NomCouleur(Atout) +
      '" title="' + NomCouleur(Atout) + '" style="' + Px(1196, 12, 50, 50) + '">';
  if Preneur <> 0 then
    h := h + '<div class="bl-info" style="left:800px;top:116px">Preneur : ' + NomJoueur(Preneur) + '</div>';

  // les plis ramassés par chaque équipe
  if NbPlis[1] > 0 then
    h := h + '<img class="bl-carte" src="' + IMG + 'cartes/dos.webp" alt="" style="' + Px(376, 408, 57, 88) +
      '"><div class="bl-compte" style="left:376px;top:392px">' + IntToStr(NbPlis[1]) + ' pli' +
      Copy('s', 1, Ord(NbPlis[1] > 1)) + '</div>';
  if NbPlis[2] > 0 then
    h := h + '<img class="bl-carte" src="' + IMG + 'cartes/dos.webp" alt="" style="' + Px(832, 168, 57, 88) +
      '"><div class="bl-compte" style="left:832px;top:258px">' + IntToStr(NbPlis[2]) + ' pli' +
      Copy('s', 1, Ord(NbPlis[2] > 1)) + '</div>';

  // la carte retournée pendant les enchères, puis le pli en cours
  if (Phase in [phEnchere1, phEnchere2, phPersonne]) and not AttenteTapis then
    h := h + HtmlCarte(Retourne, 588, 276, PLI_L, PLI_H, 'bl-retourne');
  if Phase in [phJeu, phPliFini] then
    for j := 1 to 4 do
      if Pli[j] <> AUCUNE then
      begin
        cls := '';
        if (Phase = phPliFini) and (j = GagnantPli) then cls := 'bl-gagnant';
        h := h + HtmlCarte(Pli[j], PLI_X[j], PLI_Y[j], PLI_L, PLI_H, cls);
      end;

  // ce que disent les joueurs
  if not AttenteTapis then
    for j := 1 to 4 do
      if Annonces[j] <> '' then
        h := h + '<div class="bl-bulle" style="left:' + IntToStr(BULLE_X[j]) + 'px;top:' +
          IntToStr(BULLE_Y[j]) + 'px">' + Echapper(Annonces[j]) + '</div>';

  texte := Message;
  if AttendHumain and (Phase = phJeu) then
  begin
    if NbCartesJouees = 0 then texte := 'À toi de commencer : choisis une carte.'
    else if texte = '' then texte := 'À toi de jouer.'
    else texte := texte + ' À toi.';
  end;
  if (texte <> '') and not AttenteTapis then
    h := h + '<div class="bl-message" role="status" aria-live="polite">' + Echapper(texte) + '</div>';

  // ta main
  if not AttenteTapis then
  begin
    n := Length(Mains[1]);
    x0 := MAIN_X0 + (8 - n) * (MAIN_PAS div 2);
    monTour := AttendHumain and (Phase = phJeu);
    for i := 0 to n - 1 do
    begin
      c := Mains[1][i];
      if monTour then
      begin
        if EstLegal(1, c) then
          h := h + '<button class="bl-main bl-jouable" data-act="carte" data-i="' + IntToStr(i) +
            '" style="' + Px(x0 + i * MAIN_PAS, MAIN_Y, CARTE_L, CARTE_H) + '" aria-label="Jouer ' +
            LeCarte(c) + '"><img src="' + ImageCarte(c) + '" alt=""></button>'
        else
          h := h + '<div class="bl-main bl-interdite" style="' +
            Px(x0 + i * MAIN_PAS, MAIN_Y, CARTE_L, CARTE_H) + '"><img src="' + ImageCarte(c) +
            '" alt="' + NomCarte(c) + ' (interdite)"></div>';
      end
      else
        h := h + '<div class="bl-main" style="' + Px(x0 + i * MAIN_PAS, MAIN_Y, CARTE_L, CARTE_H) +
          '"><img src="' + ImageCarte(c) + '" alt="' + NomCarte(c) + '"></div>';
    end;
  end;

  h := h + BoutonsHaut;
  if not AttenteTapis then
  begin
    if AttendHumain and (Phase in [phEnchere1, phEnchere2]) and not ReglesOuvertes then
      h := h + HtmlEnchere;
    if Phase in [phDonneFinie, phPartieFinie] then h := h + HtmlResultat;
  end;
  if ReglesOuvertes then h := h + HtmlRegles;
  Scene.innerHTML := h;
end;

procedure Afficher;
begin
  if SurTable then AfficherTable else AfficherMenu;
end;

{ ------------------------------------------------------------ déroulement }

procedure Avancer; forward;

procedure Pas;
begin
  Minuteur := 0;
  if Etape then Sauver;
  Afficher;
  Avancer;
end;

// Programme le prochain coup des joueurs artificiels
procedure Avancer;
var
  delai: Integer;
begin
  if Minuteur <> 0 then window.clearTimeout(Minuteur);
  Minuteur := 0;
  if not SurTable or AttenteTapis or ReglesOuvertes then Exit;
  if AttendHumain or (Phase in [phAccueil, phDonneFinie, phPartieFinie]) then Exit;
  case Phase of
    phPliFini: delai := DELAI_PLI;
    phPersonne: delai := DELAI_REDONNE;
  else
    delai := DELAI_IA;
  end;
  Minuteur := window.setTimeout(@Pas, delai);
end;

procedure Action(const act: string; el: TJSHTMLElement);
begin
  if act = 'nouveau' then
  begin
    NouvellePartie;
    SurTable := True;
    AttenteTapis := True;
    Sauver;
  end
  else if act = 'reprendre' then
  begin
    if ChargerEtat(Sauvegarde) then
    begin
      SurTable := True;
      AttenteTapis := False;
    end
    else
      try
        window.localStorage.removeItem(CLE_SAUVEGARDE);
      except
      end;
  end
  else if act = 'menu' then
  begin
    Sauver;
    SurTable := False;
  end
  else if act = 'regles' then ReglesOuvertes := True
  else if act = 'fermer-regles' then ReglesOuvertes := False
  else if act = 'tapis' then AttenteTapis := False
  else if act = 'prendre' then HumainEnchere(True, AUCUNE)
  else if act = 'passer' then HumainEnchere(False, AUCUNE)
  else if act = 'couleur' then HumainEnchere(True, StrToIntDef(String(el.dataset['k']), AUCUNE))
  else if act = 'carte' then HumainJoue(StrToIntDef(String(el.dataset['i']), -1))
  else if act = 'suivant' then DonneSuivante
  else Exit;
  if SurTable then Sauver;
  Afficher;
  Avancer;
  // garder le clavier au bon endroit après avoir redessiné
  if act = 'regles' then
    TJSHTMLElement(Scene.querySelector('[data-act="fermer-regles"]')).focus
  else if (act = 'carte') or (act = 'tapis') or (act = 'prendre') or (act = 'passer') or
          (act = 'couleur') or (act = 'suivant') or (act = 'fermer-regles') then
    Cadre.focus;
end;

procedure SurClic(Event: TJSEvent);
var
  el: TJSElement;
begin
  // l'élément cliqué ou son parent le plus proche qui porte une action
  el := TJSElement(Event.target);
  while (el <> nil) and not el.hasAttribute('data-act') do el := el.parentElement;
  if el = nil then Exit;
  Event.preventDefault;
  Action(String(TJSHTMLElement(el).dataset['act']), TJSHTMLElement(el));
end;

procedure SurTouche(Event: TJSEvent);
var
  ev: TJSKeyboardEvent;
  n: Integer;
begin
  ev := TJSKeyboardEvent(Event);
  if ev.ctrlKey or ev.altKey or ev.metaKey then Exit;
  if (ev.key = 'Escape') and ReglesOuvertes then
  begin
    Action('fermer-regles', nil);
    Exit;
  end;
  // les touches 1 à 8 jouent la carte correspondante
  if SurTable and AttendHumain and (Phase = phJeu) and (Length(ev.key) = 1) and
     (ev.key[1] in ['1'..'8']) then
  begin
    n := Ord(ev.key[1]) - Ord('1');
    if (n <= High(Mains[1])) and EstLegal(1, Mains[1][n]) then
    begin
      ev.preventDefault;
      HumainJoue(n);
      Sauver;
      Afficher;
      Avancer;
    end;
  end;
end;

procedure Redimensionner(Event: TJSEvent);  {$WARN 5024 off} // Event : non utilisé
var
  echelle: Double;
begin
  echelle := Cadre.clientWidth / LARGEUR;
  Cadre.style.setProperty('height', FloatToStr(HAUTEUR * echelle) + 'px');
  Scene.style.setProperty('transform', 'scale(' + FloatToStr(echelle) + ')');
end;

begin
  Cadre := TJSHTMLElement(document.getElementById('belote'));
  if Cadre = nil then Exit;
  Cadre.innerHTML := '';
  Scene := TJSHTMLElement(document.createElement('div'));
  Scene.className := 'bl-scene';
  Cadre.appendChild(Scene);
  Cadre.addEventListener('click', TJSRawEventHandler(@SurClic));
  Cadre.addEventListener('keydown', TJSRawEventHandler(@SurTouche));
  window.addEventListener('resize', TJSRawEventHandler(@Redimensionner));
  Redimensionner(nil);
  Afficher;
end.
