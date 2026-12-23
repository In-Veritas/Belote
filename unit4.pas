unit Unit4;  // PREMIER TOUR D'ENCHÈRES : « Je prends » ou « Une ! »

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls;

type

  { TForm4 }

  TForm4 = class(TForm)
    Image4: TImage;
    Image1: TImage;
    Panel1: TPanel;
    Panel2: TPanel;
    procedure FormShow(Sender: TObject);
    procedure Panel1Click(Sender: TObject);
    procedure Panel2Click(Sender: TObject);
  private
    procedure Image4MouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure Image4MouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
  public
    Choix: Integer;   // 1 = je prends, 0 = je passe
  end;

var
  Form4: TForm4;

implementation

{$R *.lfm}

uses Types, BeloteCore, Unit2;

const
  // les boutons dessinés sur une.png
  PRENDS: TRect = (Left: 186; Top: 40; Right: 290; Bottom: 132);
  PASSE: TRect = (Left: 186; Top: 158; Right: 290; Bottom: 250);

{ TForm4 }

procedure TForm4.FormShow(Sender: TObject);
begin
  Choix := 0;
  // les panneaux d'origine cachaient les boutons dessinés : on clique sur l'image
  Panel1.Visible := False;
  Panel2.Visible := False;
  Image4.OnMouseUp := @Image4MouseUp;
  Image4.OnMouseMove := @Image4MouseMove;
  Form2.MettreCarte(Image1, Retourne);
  Caption := 'Une ? Carte retournée : ' + NomCarte(Retourne);
end;

procedure TForm4.Image4MouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
begin
  if PtInRect(PRENDS, Point(X, Y)) or PtInRect(PASSE, Point(X, Y)) then
    Image4.Cursor := crHandPoint
  else
    Image4.Cursor := crDefault;
end;

procedure TForm4.Image4MouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if Button <> mbLeft then Exit;
  if PtInRect(PRENDS, Point(X, Y)) then Panel1Click(Self)
  else if PtInRect(PASSE, Point(X, Y)) then Panel2Click(Self);
end;

procedure TForm4.Panel1Click(Sender: TObject);
begin
  Choix := 1;
  Close;
end;

procedure TForm4.Panel2Click(Sender: TObject);
begin
  Choix := 0;
  Close;
end;

end.
