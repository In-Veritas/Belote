unit Unit2;  //INTERFACE PRINCIPALE : la table de jeu

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, Menus,
  StdCtrls;

type

  { TForm2 }

  TForm2 = class(TForm)
    Image1: TImage;
    Image10: TImage;
    Image11: TImage;
    Image12: TImage;
    Image13: TImage;
    Image14: TImage;
    Image15: TImage;
    Image16: TImage;
    Image17: TImage;
    Image18: TImage;
    Image19: TImage;
    Image2: TImage;
    Image20: TImage;
    Image21: TImage;
    Image22: TImage;
    Image23: TImage;
    Image3: TImage;
    Image4: TImage;
    Image5: TImage;
    Image6: TImage;
    Image7: TImage;
    Image8: TImage;
    Image9: TImage;
    ImageList1: TImageList;
    ImageList2: TImageList;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    Label7: TLabel;
    Label8: TLabel;
    MainMenu1: TMainMenu;
    MenuItem1: TMenuItem;
    Timer1: TTimer;
    procedure CarteClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormShow(Sender: TObject);
    procedure Image10Click(Sender: TObject);
    procedure MenuItem1Click(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
  private
    Prepare: Boolean;
    AttenteTapis: Boolean;   // « Cliquez sur le tapis pour commencer »
    EnDialogue: Boolean;
    FMain: array[0..7] of TImage;
    FPli: array[1..4] of TImage;
    FNoms: array[2..4] of TLabel;
    LabelScore: TLabel;
    procedure Preparer;
    procedure MenuPrincipalClick(Sender: TObject);
    procedure Relancer;
  public
    procedure Afficher;
    procedure MettreCarte(img: TImage; c: Integer);
    procedure Commencer(nouvelle: Boolean);
  end;

var
  Form2: TForm2;

function FichierSauvegarde: string;
procedure SauverPartie;
function ChargerPartie: Boolean;

implementation

{$R *.lfm}

uses BeloteCore, Unit1, Unit4, Unit5, Unit6, Unit7;

const
  DELAI_IA = 800;
  DELAI_PLI = 1500;
  DELAI_REDONNE = 2200;
  MAIN_X0 = 104;
  MAIN_Y = 528;
  MAIN_PAS = 136;
  // ImageList2 : carreau, coeur, pique, trèfle ; nos couleurs : P, C, T, K
  ICONE_COULEUR: array[0..3] of Integer = (2, 1, 3, 0);

{ ------------------------------------------------------------ sauvegarde }

function FichierSauvegarde: string;
begin
  Result := IncludeTrailingPathDelimiter(GetAppConfigDir(False)) + 'belote.sav';
end;

procedure SauverPartie;
var
  f: TStringList;
begin
  f := TStringList.Create;
  try
    try
      if Phase = phPartieFinie then
        DeleteFile(FichierSauvegarde)
      else if Phase <> phAccueil then
      begin
        ForceDirectories(ExtractFilePath(FichierSauvegarde));
        f.Text := SauverEtat;
        f.SaveToFile(FichierSauvegarde + '.tmp');
        DeleteFile(FichierSauvegarde);
        RenameFile(FichierSauvegarde + '.tmp', FichierSauvegarde);
      end;
    except
      // pas de sauvegarde possible : on continue à jouer
    end;
  finally
    f.Free;
  end;
end;

function ChargerPartie: Boolean;
var
  f: TStringList;
begin
  Result := False;
  if not FileExists(FichierSauvegarde) then Exit;
  f := TStringList.Create;
  try
    try
      f.LoadFromFile(FichierSauvegarde);
      Result := ChargerEtat(f.Text);
    except
      Result := False;
    end;
  finally
    f.Free;
  end;
end;

{ TForm2 }

procedure TForm2.Preparer;
var
  i: Integer;
  item: TMenuItem;
begin
  if Prepare then Exit;
  Prepare := True;
  FMain[0] := Image2; FMain[1] := Image3; FMain[2] := Image4; FMain[3] := Image5;
  FMain[4] := Image6; FMain[5] := Image7; FMain[6] := Image8; FMain[7] := Image9;
  for i := 0 to 7 do FMain[i].Tag := i;
  FPli[1] := Image14;   // toi, en bas
  FPli[2] := Image16;   // Giovanni, à gauche
  FPli[3] := Image15;   // Paul, en face
  FPli[4] := Image17;   // Martiniel, à droite
  FNoms[2] := Label4;
  FNoms[3] := Label5;
  FNoms[4] := Label6;

  LabelScore := TLabel.Create(Self);
  LabelScore.Parent := Self;
  LabelScore.Font.Assign(Label3.Font);
  LabelScore.Left := 152;
  LabelScore.Top := 24;

  // le message du jeu, sous le tapis
  Label7.AutoSize := False;
  Label7.Left := 288;
  Label7.Top := 482;
  Label7.Width := 700;
  Label7.Height := 26;
  Label7.Alignment := taCenter;
  Label7.WordWrap := True;
  Label7.Font.Height := -16;
  Label7.BringToFront;

  item := TMenuItem.Create(MainMenu1);
  item.Caption := 'Menu principal';
  item.OnClick := @MenuPrincipalClick;
  MainMenu1.Items.Add(item);
end;

procedure TForm2.MettreCarte(img: TImage; c: Integer);
begin
  // ImageList1 : 0 = dos, puis 7P 7C 7T 7K 8P ... AK
  if c = AUCUNE then
    ImageList1.GetBitmap(0, img.Picture.Bitmap)
  else
    ImageList1.GetBitmap(Valeur(c) * 4 + Couleur(c) + 1, img.Picture.Bitmap);
end;

procedure TForm2.Afficher;
var
  i, j, n, x0: Integer;
  monTour, jouable: Boolean;
  texte, nom: string;
begin
  Preparer;
  n := Length(Mains[1]);
  x0 := MAIN_X0 + (8 - n) * (MAIN_PAS div 2);
  monTour := AttendHumain and (Phase = phJeu);
  for i := 0 to 7 do
    if (i < n) and not AttenteTapis then
    begin
      MettreCarte(FMain[i], Mains[1][i]);
      jouable := monTour and EstLegal(1, Mains[1][i]);
      FMain[i].Enabled := jouable;
      if jouable then
      begin
        FMain[i].Cursor := crHandPoint;
        FMain[i].Top := MAIN_Y - 14;
      end
      else
      begin
        FMain[i].Cursor := crDefault;
        FMain[i].Top := MAIN_Y;
      end;
      FMain[i].Left := x0 + i * MAIN_PAS;
      FMain[i].Visible := True;
    end
    else
      FMain[i].Visible := False;

  for j := 1 to 4 do
  begin
    FPli[j].Visible := (Phase in [phJeu, phPliFini]) and (Pli[j] <> AUCUNE);
    if FPli[j].Visible then MettreCarte(FPli[j], Pli[j]);
  end;
  Image18.Visible := (Phase in [phEnchere1, phEnchere2, phPersonne]) and not AttenteTapis;
  if Image18.Visible then MettreCarte(Image18, Retourne);
  Image20.Visible := NbPlis[1] > 0;   // les plis de ton équipe
  Image19.Visible := NbPlis[2] > 0;
  if Image20.Visible then MettreCarte(Image20, AUCUNE);
  if Image19.Visible then MettreCarte(Image19, AUCUNE);

  if Atout <> AUCUNE then
  begin
    Label2.Caption := 'Atout : ' + NomCouleur(Atout);
    ImageList2.GetBitmap(ICONE_COULEUR[Atout], Image23.Picture.Bitmap);
    Image23.Visible := True;
  end
  else
  begin
    Label2.Caption := 'Atout : ?';
    Image23.Visible := False;
  end;
  Label2.Left := 1200 - Label2.Width;
  if NumPli > 0 then Label3.Caption := 'Pli : ' + IntToStr(NumPli) + '/8'
  else Label3.Caption := 'Donne ' + IntToStr(NumDonne);
  if Preneur <> 0 then Label8.Caption := 'Preneur : ' + NomJoueur(Preneur)
  else Label8.Caption := '';
  LabelScore.Caption := 'Nous ' + IntToStr(Scores[1]) + ' - Eux ' + IntToStr(Scores[2]) +
    '  (en ' + IntToStr(POINTS_CIBLE) + ')';

  for j := 2 to 4 do
  begin
    nom := NomJoueur(j);
    if Donneur = j then nom := nom + ' (donneur)';
    if (Annonces[j] <> '') and not AttenteTapis then nom := nom + LineEnding + Annonces[j];
    FNoms[j].Caption := nom;
  end;

  texte := Message;
  if AttenteTapis then
    texte := 'Clique sur le tapis pour commencer.'
  else if monTour then
  begin
    if texte = '' then texte := 'À toi de jouer.' else texte := texte + ' À toi.';
  end;
  if (Annonces[1] <> '') and not AttenteTapis then texte := 'Toi : ' + Annonces[1] + '. ' + texte;
  Label7.Caption := texte;
end;

procedure TForm2.Relancer;
begin
  Timer1.Enabled := False;
  if AttenteTapis or EnDialogue then Exit;
  case Phase of
    phPliFini: Timer1.Interval := DELAI_PLI;
    phPersonne: Timer1.Interval := DELAI_REDONNE;
  else
    Timer1.Interval := DELAI_IA;
  end;
  Timer1.Enabled := True;
end;

procedure TForm2.Commencer(nouvelle: Boolean);
begin
  Preparer;
  AttenteTapis := nouvelle;
  EnDialogue := False;
  SauverPartie;
  Afficher;
end;

procedure TForm2.FormShow(Sender: TObject);
begin
  Afficher;
  Relancer;
end;

procedure TForm2.Image10Click(Sender: TObject);
begin
  if AttenteTapis then
  begin
    AttenteTapis := False;
    Afficher;
    Relancer;
  end;
end;

procedure TForm2.CarteClick(Sender: TObject);
begin
  if EnDialogue or not (AttendHumain and (Phase = phJeu)) then Exit;
  if HumainJoue((Sender as TImage).Tag) then
  begin
    SauverPartie;
    Afficher;
    Relancer;
  end;
end;

// La boucle du jeu : les joueurs artificiels jouent l'un après l'autre,
// et les fenêtres d'enchères et de résultats s'ouvrent quand il le faut.
procedure TForm2.Timer1Timer(Sender: TObject);
begin
  Timer1.Enabled := False;
  if EnDialogue or AttenteTapis then Exit;

  if Phase in [phDonneFinie, phPartieFinie] then
  begin
    EnDialogue := True;
    Form6.ShowModal;
    EnDialogue := False;
    DonneSuivante;
  end
  else if AttendHumain then
  begin
    if Phase = phEnchere1 then
    begin
      EnDialogue := True;
      Form4.ShowModal;
      EnDialogue := False;
      HumainEnchere(Form4.Choix = 1, AUCUNE);
    end
    else if Phase = phEnchere2 then
    begin
      EnDialogue := True;
      Form5.ShowModal;
      EnDialogue := False;
      HumainEnchere(Form5.Choix <> AUCUNE, Form5.Choix);
    end
    else
    begin
      Afficher;    // à toi de jouer : on attend un clic sur une carte
      Exit;
    end;
  end
  else
    Etape;

  SauverPartie;
  Afficher;
  Relancer;
end;

procedure TForm2.MenuItem1Click(Sender: TObject);
begin
  Form7.ShowModal;
end;

procedure TForm2.MenuPrincipalClick(Sender: TObject);
begin
  Timer1.Enabled := False;
  SauverPartie;
  Form2.Hide;
  Form1.Show;
end;

procedure TForm2.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  Timer1.Enabled := False;
  SauverPartie;
  Application.Terminate;
end;

end.
