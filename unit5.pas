unit Unit5;  // DEUXIÈME TOUR D'ENCHÈRES : choisir une autre couleur

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls;

type

  { TForm5 }

  TForm5 = class(TForm)
    Image1: TImage;
    Panel2: TPanel;
    Panel3: TPanel;
    Panel4: TPanel;
    procedure FormShow(Sender: TObject);
    procedure Image1MouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure Image1MouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure Panel2Click(Sender: TObject);
    procedure Panel3Click(Sender: TObject);
    procedure Panel4Click(Sender: TObject);
  private
    Prepare: Boolean;
    Interdit: TPanel;
    Passer: TButton;
    function ZoneCouleur(X, Y: Integer): Integer;
    procedure Choisir(k: Integer);
    procedure PasserClick(Sender: TObject);
  public
    Choix: Integer;   // la couleur choisie (0..3), AUCUNE pour passer
  end;

var
  Form5: TForm5;

implementation

{$R *.lfm}

uses Types, BeloteCore;

const
  // les couleurs dessinées sur deux.png : pique, coeur, trèfle, carreau
  ZONES: array[0..3] of TRect = (
    (Left: 168; Top: 32; Right: 272; Bottom: 138),
    (Left: 24; Top: 160; Right: 128; Bottom: 266),
    (Left: 32; Top: 32; Right: 136; Bottom: 138),
    (Left: 168; Top: 160; Right: 272; Bottom: 266));

{ TForm5 }

function TForm5.ZoneCouleur(X, Y: Integer): Integer;
var
  k: Integer;
begin
  Result := AUCUNE;
  for k := 0 to 3 do
    if PtInRect(ZONES[k], Point(X, Y)) then Exit(k);
end;

procedure TForm5.FormShow(Sender: TObject);
var
  k: Integer;
begin
  Choix := AUCUNE;
  if not Prepare then
  begin
    Prepare := True;
    // les panneaux d'origine cachaient les couleurs dessinées
    Panel2.Visible := False;
    Panel3.Visible := False;
    Panel4.Visible := False;
    Interdit := TPanel.Create(Self);
    Interdit.Parent := Self;
    Interdit.Caption := 'Impossible';
    Interdit.Enabled := False;
    Passer := TButton.Create(Self);
    Passer.Parent := Self;
    Passer.Caption := 'Je passe';
    Passer.SetBounds(100, 306, 100, 30);
    Passer.OnClick := @PasserClick;
    ClientHeight := 344;
  end;
  // on ne peut pas reprendre la couleur de la carte retournée
  k := Couleur(Retourne);
  Interdit.SetBounds(ZONES[k].Left, ZONES[k].Top, ZONES[k].Right - ZONES[k].Left,
    ZONES[k].Bottom - ZONES[k].Top);
  Interdit.BringToFront;
  Caption := 'Deux ? Tout sauf ' + NomCouleur(k);
end;

procedure TForm5.Image1MouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
var
  k: Integer;
begin
  k := ZoneCouleur(X, Y);
  if (k <> AUCUNE) and (k <> Couleur(Retourne)) then Image1.Cursor := crHandPoint
  else Image1.Cursor := crDefault;
end;

procedure TForm5.Image1MouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if Button = mbLeft then Choisir(ZoneCouleur(X, Y));
end;

procedure TForm5.Choisir(k: Integer);
begin
  if (k = AUCUNE) or (k = Couleur(Retourne)) then Exit;
  Choix := k;
  Close;
end;

procedure TForm5.PasserClick(Sender: TObject);
begin
  Choix := AUCUNE;
  Close;
end;

// les anciens panneaux : carreau, trèfle, coeur
procedure TForm5.Panel2Click(Sender: TObject);
begin
  Choisir(3);
end;

procedure TForm5.Panel3Click(Sender: TObject);
begin
  Choisir(2);
end;

procedure TForm5.Panel4Click(Sender: TObject);
begin
  Choisir(1);
end;

end.
