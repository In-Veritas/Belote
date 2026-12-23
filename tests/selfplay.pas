program SelfPlay;
{ Tests du moteur : des milliers de parties jouées par les joueurs
  artificiels, avec vérification des règles et de la sauvegarde.
  Compiler : fpc -Fu.. tests/selfplay.pas && ./tests/selfplay }
{$mode objfpc}{$H+}
uses SysUtils, BeloteCore;

var
  echecs: Integer = 0;

procedure Verifier(cond: Boolean; const msg: string);
begin
  if not cond then
  begin
    Inc(echecs);
    if echecs <= 20 then WriteLn('ECHEC: ', msg);
  end;
end;

function C(const id: string): Integer;
begin
  Result := (Pos(id[2], COULEUR_LETTRE) - 1) * 8 + Pos(id[1], VALEUR_LETTRE) - 1;
end;

procedure PreparerPli(atout_, entame_: Integer; const poses: array of string);
var
  j, i: Integer;
begin
  Atout := atout_;
  for j := 1 to 4 do Pli[j] := AUCUNE;
  Entame := entame_;
  j := entame_;
  for i := 0 to High(poses) do
  begin
    Pli[j] := C(poses[i]);
    j := Suivant(j);
  end;
  Tour := j;
  Phase := phJeu;
end;

procedure DonnerMain(j: Integer; const ids: array of string);
var
  i: Integer;
begin
  SetLength(Mains[j], Length(ids));
  for i := 0 to High(ids) do Mains[j][i] := C(ids[i]);
end;

procedure TestsRegles;
const P = 0; Co = 1; T = 2; K = 3;
begin
  // fournir la couleur demandée
  PreparerPli(T, 2, ['AC']);
  DonnerMain(3, ['7C', 'VT', 'AP']);
  Verifier(EstLegal(3, C('7C')), 'fournir: 7C ok');
  Verifier(not EstLegal(3, C('VT')), 'fournir: couper interdit si on a la couleur');
  Verifier(not EstLegal(3, C('AP')), 'fournir: défausse interdite');

  // couper quand on n'a pas la couleur et que l'adversaire est maître
  PreparerPli(T, 2, ['AC']);
  DonnerMain(3, ['7T', 'AP']);
  Verifier(EstLegal(3, C('7T')), 'couper: 7T ok');
  Verifier(not EstLegal(3, C('AP')), 'couper obligatoire');

  // partenaire maître : on joue ce qu'on veut
  PreparerPli(T, 1, ['AC', '7C']);
  DonnerMain(3, ['7T', 'AP']);
  Verifier(EstLegal(3, C('AP')), 'partenaire maître: défausse ok');
  Verifier(EstLegal(3, C('7T')), 'partenaire maître: atout ok aussi');

  // surcouper
  PreparerPli(T, 4, ['AC', '9T']);          // 4 entame, 1 coupe au 9
  DonnerMain(2, ['VT', '7T', 'AP']);
  Verifier(EstLegal(2, C('VT')), 'surcouper avec le valet');
  Verifier(not EstLegal(2, C('7T')), 'sous-couper interdit si on peut surcouper');
  Verifier(not EstLegal(2, C('AP')), 'défausse interdite');

  // sous-couper si on ne peut pas surcouper
  PreparerPli(T, 4, ['AC', 'VT']);
  DonnerMain(2, ['7T', 'AP']);
  Verifier(EstLegal(2, C('7T')), 'sous-couper obligatoire');
  Verifier(not EstLegal(2, C('AP')), 'défausse interdite quand on a atout');

  // monter à l'atout
  PreparerPli(T, 1, ['AT']);
  DonnerMain(2, ['7T', '9T', 'XT']);
  Verifier(EstLegal(2, C('9T')), 'monter: 9 bat as');
  Verifier(not EstLegal(2, C('XT')), 'monter: 10 ne bat pas as');
  Verifier(not EstLegal(2, C('7T')), 'monter obligatoire');
  PreparerPli(T, 1, ['VT']);
  DonnerMain(2, ['7T', 'AP']);
  Verifier(EstLegal(2, C('7T')), 'pas pu monter: 7T ok');
  Verifier(not EstLegal(2, C('AP')), 'pas pu monter: fournir atout');

  // monter même quand le partenaire est maître (règle officielle)
  PreparerPli(T, 3, ['AT', 'XT']);            // 3 entame, 4 sous l'as
  DonnerMain(1, ['9T', '7T']);
  Verifier(EstLegal(1, C('9T')) and not EstLegal(1, C('7T')), 'monter avec partenaire maître');

  // entame libre
  PreparerPli(T, 1, []);
  DonnerMain(1, ['9T', 'AP']);
  Verifier(EstLegal(1, C('AP')) and EstLegal(1, C('9T')), 'entame libre');
  Verifier(not EstLegal(1, C('AC')), 'carte absente de la main');
  if echecs = 0 then WriteLn('règles: ok');
end;

var
  donnes, parties, prises, prises2, rempli, capots, redonnes, i, j, k, n,
    gagne1, gagne2, coups, idx: Integer;
  sauve, s2: string;
  pointsPli: Integer;
  vues: array[0..31] of Integer;
  avecHumain: Boolean;
  pts1: Integer;
begin
  TestsRegles;
  RandSeed := 12345;
  donnes := 0; parties := 0; prises := 0; prises2 := 0; rempli := 0; capots := 0;
  redonnes := 0; gagne1 := 0; gagne2 := 0;
  for k := 1 to 2 do
  begin
    avecHumain := k = 2;   // 2e série : le joueur 1 joue au hasard via l'API humaine
    HumainAuto := not avecHumain;
    for n := 1 to 1500 do
    begin
      NouvellePartie;
      while Phase <> phPartieFinie do
      begin
        // vérifications au début de chaque donne
        if (Phase = phEnchere1) and (Length(Mains[1]) = 5) and (NumPli = 0) and (Atout = AUCUNE) then
        begin
          for i := 0 to 31 do vues[i] := 0;
          for j := 1 to 4 do
            for i := 0 to High(Mains[j]) do Inc(vues[Mains[j][i]]);
          for i := 0 to High(Talon) do Inc(vues[Talon[i]]);
          Inc(vues[Retourne]);
          for i := 0 to 31 do Verifier(vues[i] = 1, 'distribution: carte ' + IntToStr(i));
        end;

        // la sauvegarde doit se recharger à l'identique
        if Random(7) = 0 then
        begin
          sauve := SauverEtat;
          Verifier(ChargerEtat(sauve), 'chargement');
          s2 := SauverEtat;
          Verifier(sauve = s2, 'sauvegarde identique');
        end;

        if AttendHumain and avecHumain then
        begin
          if Phase = phJeu then
          begin
            repeat
              idx := Random(Length(Mains[1]));
            until EstLegal(1, Mains[1][idx]);
            Verifier(HumainJoue(idx), 'humain joue');
          end
          else
            HumainEnchere(Random(3) = 0, Random(4));
          Continue;
        end;

        case Phase of
          phJeu:
            begin
              // il y a toujours au moins un coup légal
              coups := 0;
              for i := 0 to High(Mains[Tour]) do
                if EstLegal(Tour, Mains[Tour][i]) then Inc(coups);
              Verifier(coups > 0, 'aucun coup légal');
              if AttendHumain then
              begin
                // série 1 : le joueur 1 est aussi une IA (via Etape impossible) ;
                // on joue la première carte légale
                for i := 0 to High(Mains[1]) do
                  if EstLegal(1, Mains[1][i]) then
                  begin
                    HumainJoue(i);
                    Break;
                  end;
              end
              else
              begin
                i := Pli[Tour];
                Verifier(i = AUCUNE, 'joueur a déjà joué');
                Etape;
              end;
            end;
          phEnchere1, phEnchere2:
            begin
              if AttendHumain then HumainEnchere(False, 0) else Etape;
              if Phase = phJeu then
              begin
                Inc(prises);
                if Annonces[Preneur] <> 'Je prends' then Inc(prises2);
                for j := 1 to 4 do Verifier(Length(Mains[j]) = 8, 'mains de 8 cartes');
                if Annonces[Preneur] <> 'Je prends' then
                  Verifier(Atout <> Couleur(Retourne), 'deuxième tour: autre couleur');
              end;
            end;
          phPliFini:
            begin
              pointsPli := 0;
              for j := 1 to 4 do
              begin
                Verifier(Pli[j] <> AUCUNE, 'pli incomplet');
                Inc(pointsPli, PointsCarte(Pli[j]));
              end;
              Etape;
            end;
          phPersonne:
            begin
              Inc(redonnes);
              Etape;
            end;
          phDonneFinie:
            begin
              Inc(donnes);
              if ResCapot then Inc(capots)
              else
              begin
                Verifier(PointsCartes[1] + PointsCartes[2] = 162, 'total 162: ' +
                  IntToStr(PointsCartes[1]) + '+' + IntToStr(PointsCartes[2]));
              end;
              Verifier(NbPlis[1] + NbPlis[2] = 8, '8 plis');
              for j := 1 to 4 do Verifier(Length(Mains[j]) = 0, 'mains vides');
              if ResRempli then Inc(rempli);
              DonneSuivante;
            end;
        end;
      end;
      Inc(donnes);   // la dernière donne de la partie
      Inc(parties);
      if Scores[1] > Scores[2] then Inc(gagne1) else Inc(gagne2);
      pts1 := Scores[1];
    end;
    if k = 1 then
      WriteLn(Format('IA contre IA : %d parties, équipe 1 gagne %d, équipe 2 gagne %d',
        [parties, gagne1, gagne2]))
    else
      WriteLn(Format('joueur 1 au hasard : %d parties, équipe 1 gagne %d, équipe 2 gagne %d',
        [parties, gagne1, gagne2]));
    WriteLn(Format('  %d donnes, prises %d (%d au 2e tour), redonnes %d, contrats remplis %d, capots %d, %.1f donnes par partie',
      [donnes, prises, prises2, redonnes, rempli, capots, donnes / parties]));
    donnes := 0; parties := 0; prises := 0; prises2 := 0; rempli := 0; capots := 0;
    redonnes := 0; gagne1 := 0; gagne2 := 0;
  end;
  Verifier(not ChargerEtat('n''importe quoi'), 'sauvegarde invalide refusée');
  Verifier(not ChargerEtat('BELOTE-SAVE 1 4 1 2'), 'sauvegarde tronquée refusée');
  if pts1 < 0 then WriteLn;
  if echecs = 0 then WriteLn('tout est ok') else
  begin
    WriteLn(echecs, ' échecs');
    Halt(1);
  end;
end.
