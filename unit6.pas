unit Unit6;  // RÉSULTATS DE LA DONNE

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls;

type

  { TForm6 }

  TForm6 = class(TForm)
    Image1: TImage;
    ImageList1: TImageList;
    Label1: TLabel;
    Label2: TLabel;
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormShow(Sender: TObject);
  private
    Prepare: Boolean;
    Bouton: TButton;
    procedure BoutonClick(Sender: TObject);
  public

  end;

var
  Form6: TForm6;

implementation

{$R *.lfm}

uses BeloteCore;

{ TForm6 }

procedure TForm6.FormShow(Sender: TObject);
var
  gagne: Boolean;
  texte: string;
begin
  if not Prepare then
  begin
    Prepare := True;
    Bouton := TButton.Create(Self);
    Bouton.Parent := Self;
    Bouton.SetBounds(175, 450, 150, 34);
    Bouton.OnClick := @BoutonClick;
    Label1.BringToFront;
    Label2.AutoSize := False;
    Label2.WordWrap := True;
    Label2.SetBounds(16, 12, 468, 118);
    Label1.Top := 140;
    Label2.Font.Height := -20;
    Label2.Font.Color := clWhite;
    Label2.Color := clBlack;
    Label2.Transparent := False;
  end;
  // ImageList1 : 0 = dedans, 1 = gagné (pour ton équipe)
  gagne := (Equipe(Preneur) = 1) = ResRempli;
  ImageList1.GetBitmap(Ord(gagne), Image1.Picture.Bitmap);
  Label1.Caption := 'Points : ' + IntToStr(ResPoints[1]) + ' - ' + IntToStr(ResPoints[2]);
  texte := ResTexte + LineEnding;
  if JoueurBelote <> 0 then
    texte := texte + 'Belote et rebelote pour ' + NomDansPhrase(JoueurBelote) + ' (+20).' + LineEnding;
  texte := texte + 'Score : nous ' + IntToStr(Scores[1]) + ', eux ' + IntToStr(Scores[2]) + '.';
  if Phase = phPartieFinie then
  begin
    if Scores[1] > Scores[2] then texte := texte + LineEnding + 'Toi et Paul gagnez la partie !'
    else texte := texte + LineEnding + 'Giovanni et Martiniel gagnent la partie.';
    Bouton.Caption := 'Nouvelle partie';
  end
  else
    Bouton.Caption := 'Donne suivante';
  Label2.Caption := texte;
end;

procedure TForm6.BoutonClick(Sender: TObject);
begin
  Close;
end;

procedure TForm6.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  // la partie continue (avant, fermer cette fenêtre quittait le jeu)
  CloseAction := caHide;
end;

end.
