unit uMain;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.ExtCtrls,
  GR32, GR32_Image, System.Math;

const
  // Risoluzioni disponibili
  RESOLUTION_COUNT = 10;

type
  TResolutionData = record
    W, H: Integer;
    Name: string;
  end;

const
  Resolutions: array[0..RESOLUTION_COUNT-1] of TResolutionData = (
    (W: 640;  H: 480;  Name: '640x480'),
    (W: 800;  H: 600;  Name: '800x600'),
    (W: 1024; H: 768;  Name: '1024x768'),
    (W: 1152; H: 864;  Name: '1152x864'),
    (W: 1280; H: 720;  Name: '1280x720'),
    (W: 1280; H: 800;  Name: '1280x800'),
    (W: 1280; H: 1024; Name: '1280x1024'),
    (W: 1600; H: 900;  Name: '1600x900'),
    (W: 1600; H: 1200; Name: '1600x1200'),
    (W: 1920; H: 1200; Name: '1920x1200')
  );

  // Scaling e fisica
  APS = 1.3;        // Ape size scale
  VK = 6;           // Power -> pixels per second
  WK = 6;           // Wind -> push
  SDT = 1 / 120;    // Banana time step
  DEG = PI / 180;

  // Gravità per pianeta
  GRAV_EARTH = 9.8;
  GRAV_MOON = 1.6;
  GRAV_MARS = 3.7;
  GRAV_JUPITER = 24.8;

  // CPU skill settings: ErrorBase, ErrorDecay
  SKILL_EASY_ERR = 0.15;
  SKILL_EASY_DECAY = 0.85;
  SKILL_MEDIUM_ERR = 0.07;
  SKILL_MEDIUM_DECAY = 0.7;
  SKILL_HARD_ERR = 0.03;
  SKILL_HARD_DECAY = 0.6;

type
  TGameState = (gsMenu, gsPlaying, gsHowTo, gsAiming, gsThrowing, gsVictory, gsGameOver, gsAskQuit);
  TLookStyle = (lsModern, lsClassic);
  TApePose = (apStanding, apWindUp, apThrowing, apChest1, apChest2, apArmsUp);

  TApeData = record
    X, Y: Single;
    Score: Integer;
    Angle, Power: Single;
    Pose: TApePose;
    Alive: Boolean;
    IsCPU: Boolean;
    CPUThrowCount: Integer;
    Name: string;
  end;

  TBuildingData = record
    X, W, H: Integer;
  end;

  TFMain = class(TForm)
    pbFondo: TPaintBox32;
    tmrGame: TTimer;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure tmrGameTimer(Sender: TObject);
    procedure pbFondoPaintBuffer(Sender: TObject);
  private
    // Bitmap layers
    FSkyBmp: TBitmap32;
    FCityBmp: TBitmap32;
    FApeBmps: array[1..4, TApePose] of TBitmap32;  // 1-2 modern, 3-4 classic

    // Mappa solidi (blocchi 4x4, dimensione dinamica)
    FSolid: array of array of Boolean;
    FSolidWidth, FSolidHeight: Integer;

    // Edifici
    FBuildings: array of TBuildingData;
    FBuildingCount: Integer;

    // Giocatori
    FApe: array[1..2] of TApeData;

    // Stato gioco
    FGameState: TGameState;
    FPrevState: TGameState;
    FLookStyle: TLookStyle;
    FNumPlayers: Integer;    // 1 o 2
    FSkillLevel: Integer;    // 1=Easy, 2=Medium, 3=Hard
    FTargetScore: Integer;
    FGravityIndex: Integer;  // 1=Earth, 2=Moon, 3=Mars, 4=Jupiter
    FGravity: Single;
    FWind: Integer;
    FCurrentPlayer: Integer;
    FStarter: Integer;
    FMenuSelection: Integer;
    FShowAim: Boolean;

    // Risoluzione
    FResolutionIndex: Integer;
    FScrWidth, FScrHeight: Integer;

    // Input
    FKeyHoldStart: TDateTime;
    FKeyRepeatCount: Integer;
    FLastKeyCode: Word;
    FKeysDown: set of Byte;

    // Animazioni
    FAnimFrame: Integer;
    FAnimTimer: Integer;

    // Banana in volo
    FBananaX, FBananaY: Single;
    FBananaVX, FBananaVY: Single;
    FBananaSpin: Single;
    FBananaFlightTime: Single;
    FThrowResult: Integer;  // 0=flying, 1=hit building, 2=hit ape, 4=off screen
    FHitApe: Integer;

    // Esplosione
    FExploding: Boolean;
    FExplosionX, FExplosionY: Single;
    FExplosionRadius: Single;
    FExplosionFrame: Integer;

    // CPU
    FCPUAiming: Boolean;
    FCPUTargetAngle, FCPUTargetPower: Single;
    FCPUAnimFrame: Integer;

    // Victory/GameOver
    FWinner: Integer;

    // Colore trasparente
    FKeyColor: TColor32;

    procedure InitGame;
    procedure NewCity;
    procedure BuildSky;
    procedure BuildCity;
    procedure NewRound;
    procedure NewGame;

    procedure DrawScene;
    procedure DrawHUD;
    procedure DrawAim;
    procedure DrawBanana(X, Y, Spin: Single);
    procedure DrawMenu;
    procedure DrawHowTo;
    procedure DrawAskQuit;
    procedure DrawVictory;
    procedure DrawGameOver;
    procedure DrawRoundStart;

    procedure DrawApeModern(Bmp: TBitmap32; ApeType: Integer; Pose: TApePose; ThrowDir: Integer);
    procedure DrawApeClassic(Bmp: TBitmap32; Pose: TApePose; ThrowDir: Integer);
    procedure PreRenderApes;

    procedure FillEllipse(Bmp: TBitmap32; CX, CY, RX, RY: Single; Color: TColor32);
    procedure FillCircle(Bmp: TBitmap32; CX, CY, R: Single; Color: TColor32);
    procedure DrawLimb(Bmp: TBitmap32; X1, Y1, X2, Y2, R1, R2: Single; Color, HighlightColor: TColor32; AOX, AOY: Single);
    procedure GetArmPosition(Pose: TApePose; Side, ThrowDir: Integer; var ElbowX, ElbowY, HandX, HandY: Single);

    procedure UpdateAiming;
    procedure UpdateThrowing;
    procedure UpdateCPUAim;
    procedure StartThrow;
    procedure DoExplosion(X, Y, Radius: Single);
    procedure CheckApeDrop;
    procedure SimulateThrow(Angle, Power: Single; CheckBuildings: Boolean; var ResultCode: Integer; var EndX: Single);

    procedure ApplyResolution;

    function IsSolidAt(X, Y: Single): Boolean;
    function GetGravityName: string;
    function GetSkillName: string;
    function GetMenuItemText(Index: Integer): string;
  public
  end;

var
  FMain: TFMain;

implementation

{$R *.dfm}

// Colori
function RGB32(R, G, B: Byte; A: Byte = 255): TColor32;
begin
  Result := Color32(R, G, B, A);
end;

procedure TFMain.FormCreate(Sender: TObject);
begin
  Randomize;

  // Valori iniziali
  FNumPlayers := 1;
  FSkillLevel := 2;
  FTargetScore := 5;
  FGravityIndex := 1;
  FLookStyle := lsModern;
  FMenuSelection := 1;
  FGameState := gsMenu;
  FResolutionIndex := 0;  // 640x480 default

  // Applica risoluzione iniziale
  ApplyResolution;

  KeyPreview := True;
  DoubleBuffered := True;

  FKeyColor := RGB32(255, 0, 255, 0);  // Trasparente (alpha=0)

  // Pre-render gorilla
  PreRenderApes;

  // Init menu
  InitGame;

  // Timer a 30 FPS (già creato nel DFM)
  tmrGame.Enabled := True;
end;

procedure TFMain.FormDestroy(Sender: TObject);
var
  AT: Integer;
  AP: TApePose;
begin
  FSkyBmp.Free;
  FCityBmp.Free;

  for AT := 1 to 4 do
    for AP := Low(TApePose) to High(TApePose) do
      if Assigned(FApeBmps[AT, AP]) then
        FApeBmps[AT, AP].Free;
end;

procedure TFMain.InitGame;
begin
  FApe[1].Name := '';
  FApe[2].Name := '';
  FApe[1].Score := 0;
  FApe[2].Score := 0;
  NewCity;
end;

procedure TFMain.NewCity;
begin
  BuildSky;
  BuildCity;

  // Posiziona gorilla sul secondo edificio da ogni lato
  if FBuildingCount >= 4 then
  begin
    FApe[1].X := FBuildings[1].X + FBuildings[1].W / 2;
    FApe[1].Y := FScrHeight - FBuildings[1].H;
    FApe[2].X := FBuildings[FBuildingCount - 2].X + FBuildings[FBuildingCount - 2].W / 2;
    FApe[2].Y := FScrHeight - FBuildings[FBuildingCount - 2].H;
  end;

  // Vento casuale
  FWind := Random(21) - 10;
  if Random(10) < 3 then
    FWind := Random(7) - 3;

  FApe[1].Alive := True;
  FApe[2].Alive := True;
  FApe[1].Pose := apStanding;
  FApe[2].Pose := apStanding;
end;

procedure TFMain.BuildSky;
var
  Y: Integer;
  F: Single;
  R, G, B: Byte;
  I, MoonX, MoonY: Integer;
  V: Byte;
begin
  if FLookStyle = lsClassic then
  begin
    // Cielo blu pieno classico
    FSkyBmp.Clear(RGB32(0, 0, 170));
  end
  else
  begin
    // Gradiente notturno
    for Y := 0 to FScrHeight - 1 do
    begin
      F := Y / (FScrHeight - 1);
      R := Round(8 + 45 * F);
      G := Round(10 + 22 * F);
      B := Round(36 + 55 * F);
      FSkyBmp.HorzLineS(0, Y, FScrWidth - 1, RGB32(R, G, B));
    end;

    // Stelle
    for I := 1 to 130 do
    begin
      V := 90 + Random(151);
      FSkyBmp.PixelS[Random(FScrWidth), Random(300)] := RGB32(V, V, V);
    end;

    // Luna
    MoonX := 120 + Random(400);
    MoonY := 50 + Random(40);
    FillCircle(FSkyBmp, MoonX, MoonY, 22, RGB32(60, 62, 90));
    FillCircle(FSkyBmp, MoonX, MoonY, 18, RGB32(232, 230, 214));
    FillCircle(FSkyBmp, MoonX - 6, MoonY - 4, 4, RGB32(206, 204, 190));
    FillCircle(FSkyBmp, MoonX + 5, MoonY + 6, 3, RGB32(206, 204, 190));
    FillCircle(FSkyBmp, MoonX + 7, MoonY - 7, 2, RGB32(206, 204, 190));
  end;
end;

procedure TFMain.BuildCity;
var
  X, W, H, I, J: Integer;
  BR, BG, BB: Byte;
  Palette: Integer;
  WX, WY: Integer;
  CX, CY: Integer;
  LitColor, DarkColor: TColor32;
begin
  // Pulisci mappa solidi
  for I := 0 to FSolidWidth - 1 do
    for J := 0 to FSolidHeight - 1 do
      FSolid[I][J] := False;

  // Sfondo trasparente
  FCityBmp.Clear(Color32(0, 0, 0, 0));

  // Genera edifici
  SetLength(FBuildings, 50);
  FBuildingCount := 0;
  X := 0;

  while X < FScrWidth - 4 do
  begin
    W := 4 * (10 + Random(9));  // 40-72 pixel
    if X + W > FScrWidth then
      W := FScrWidth - X;
    if FScrWidth - (X + W) < 36 then
      W := FScrWidth - X;

    H := 4 * (25 + Random(55));  // 100-316 pixel

    FBuildings[FBuildingCount].X := X;
    FBuildings[FBuildingCount].W := W;
    FBuildings[FBuildingCount].H := H;
    Inc(FBuildingCount);

    // Palette colori
    if FLookStyle = lsClassic then
      Palette := 6 + Random(3)
    else
      Palette := Random(6);

    case Palette of
      0: begin BR := 128; BG := 58; BB := 48; end;    // Brick
      1: begin BR := 110; BG := 112; BB := 120; end;  // Concrete
      2: begin BR := 160; BG := 140; BB := 104; end;  // Sandstone
      3: begin BR := 68; BG := 86; BB := 118; end;    // Steel blue
      4: begin BR := 58; BG := 104; BB := 104; end;   // Teal
      5: begin BR := 92; BG := 70; BB := 96; end;     // Plum
      6: begin BR := 170; BG := 0; BB := 0; end;      // Classic red
      7: begin BR := 0; BG := 170; BB := 170; end;    // Classic cyan
      8: begin BR := 170; BG := 170; BB := 170; end;  // Classic gray
    else
      begin BR := 128; BG := 128; BB := 128; end;
    end;

    // Disegna edificio
    FCityBmp.FillRectS(X, FScrHeight - H, X + W, FScrHeight, RGB32(BR, BG, BB));

    if FLookStyle = lsClassic then
    begin
      // Finestre classiche
      LitColor := RGB32(255, 255, 85);
      DarkColor := RGB32(85, 85, 85);
      WY := FScrHeight - H + 6;
      while WY <= FScrHeight - 12 do
      begin
        WX := X + 4;
        while WX <= X + W - 8 do
        begin
          if Random(10) < 7 then
            FCityBmp.FillRectS(WX, WY, WX + 4, WY + 7, LitColor)
          else
            FCityBmp.FillRectS(WX, WY, WX + 4, WY + 7, DarkColor);
          Inc(WX, 10);
        end;
        Inc(WY, 15);
      end;
    end
    else
    begin
      // Bordo superiore chiaro
      FCityBmp.HorzLineS(X, FScrHeight - H, X + W - 1, RGB32(BR + 40, BG + 40, BB + 40));
      FCityBmp.HorzLineS(X, FScrHeight - H + 1, X + W - 1, RGB32(BR + 40, BG + 40, BB + 40));
      // Bordo destro scuro
      FCityBmp.FillRectS(X + W - 2, FScrHeight - H + 2, X + W, FScrHeight,
        RGB32(Round(BR * 0.7), Round(BG * 0.7), Round(BB * 0.7)));

      // Finestre moderne
      WY := FScrHeight - H + 8;
      while WY <= FScrHeight - 14 do
      begin
        WX := X + 5;
        while WX <= X + W - 11 do
        begin
          if Random(10) < 4 then
            FCityBmp.FillRectS(WX, WY, WX + 6, WY + 9, RGB32(242 - Random(30), 214 - Random(30), 120 - Random(30)))
          else
            FCityBmp.FillRectS(WX, WY, WX + 6, WY + 9, RGB32(30, 32, 44));
          Inc(WX, 11);
        end;
        Inc(WY, 16);
      end;
    end;

    // Aggiorna mappa solidi
    for CX := X div 4 to (X + W) div 4 - 1 do
      for CY := (FScrHeight - H) div 4 to FSolidHeight - 1 do
        if (CX >= 0) and (CX < FSolidWidth) and (CY >= 0) and (CY < FSolidHeight) then
          FSolid[CX][CY] := True;

    Inc(X, W + 4);  // Gap tra edifici
  end;
end;

procedure TFMain.PreRenderApes;
var
  AT: Integer;
  AP: TApePose;
  ThrowDir: Integer;
begin
  for AT := 1 to 4 do
  begin
    if (AT = 1) or (AT = 3) then
      ThrowDir := 1
    else
      ThrowDir := -1;

    for AP := Low(TApePose) to High(TApePose) do
    begin
      FApeBmps[AT, AP] := TBitmap32.Create;
      FApeBmps[AT, AP].SetSize(110, 110);
      FApeBmps[AT, AP].Clear(Color32(0, 0, 0, 0));  // Trasparente

      if AT <= 2 then
        DrawApeModern(FApeBmps[AT, AP], AT, AP, ThrowDir)
      else
        DrawApeClassic(FApeBmps[AT, AP], AP, ThrowDir);
    end;
  end;
end;

procedure TFMain.FillEllipse(Bmp: TBitmap32; CX, CY, RX, RY: Single; Color: TColor32);
var
  Y: Integer;
  DX: Single;
  YMin, YMax: Integer;
begin
  if RY < 0.6 then RY := 0.6;
  if RX < 0.6 then RX := 0.6;

  YMin := Max(0, Floor(CY - RY));
  YMax := Min(Bmp.Height - 1, Ceil(CY + RY));

  for Y := YMin to YMax do
  begin
    if RY > 0 then
      DX := RX * Sqrt(Max(0, 1 - Sqr((Y - CY) / RY)))
    else
      DX := 0;
    if DX > 0 then
      Bmp.HorzLineS(Round(CX - DX), Y, Round(CX + DX), Color);
  end;
end;

procedure TFMain.FillCircle(Bmp: TBitmap32; CX, CY, R: Single; Color: TColor32);
begin
  FillEllipse(Bmp, CX, CY, R, R, Color);
end;

procedure TFMain.DrawLimb(Bmp: TBitmap32; X1, Y1, X2, Y2, R1, R2: Single; Color, HighlightColor: TColor32; AOX, AOY: Single);
var
  Dist: Single;
  N, K: Integer;
  T, EX, EY, R: Single;
begin
  Dist := Sqrt(Sqr(X2 - X1) + Sqr(Y2 - Y1));
  N := Max(1, Round(Dist * APS / 2));

  // Prima passata: highlight
  for K := 0 to N do
  begin
    T := K / N;
    EX := X1 + (X2 - X1) * T;
    EY := Y1 + (Y2 - Y1) * T;
    R := R1 + (R2 - R1) * T;
    FillEllipse(Bmp, AOX + (EX - 0.7) * APS, AOY + (EY - 0.7) * APS, R * APS, R * APS, HighlightColor);
  end;

  // Seconda passata: colore principale
  for K := 0 to N do
  begin
    T := K / N;
    EX := X1 + (X2 - X1) * T;
    EY := Y1 + (Y2 - Y1) * T;
    R := R1 + (R2 - R1) * T;
    FillEllipse(Bmp, AOX + EX * APS, AOY + EY * APS, R * APS, R * APS, Color);
  end;
end;

procedure TFMain.GetArmPosition(Pose: TApePose; Side, ThrowDir: Integer; var ElbowX, ElbowY, HandX, HandY: Single);
begin
  // Posizione default: knuckles on the roof
  ElbowX := Side * 20.5;
  ElbowY := -18;
  HandX := Side * 20;
  HandY := -3.3;

  case Pose of
    apWindUp:
      if Side = ThrowDir then
      begin
        ElbowX := Side * 23;
        ElbowY := -42;
        HandX := Side * 15;
        HandY := -54;
      end;

    apThrowing:
      if Side = ThrowDir then
      begin
        ElbowX := Side * 25;
        ElbowY := -40;
        HandX := Side * 31;
        HandY := -49;
      end;

    apChest1:
      if Side = -1 then
      begin
        ElbowX := Side * 21;
        ElbowY := -22;
        HandX := Side * 6;
        HandY := -28;
      end
      else
      begin
        ElbowX := Side * 24;
        ElbowY := -28;
        HandX := Side * 19;
        HandY := -38;
      end;

    apChest2:
      if Side = 1 then
      begin
        ElbowX := Side * 21;
        ElbowY := -22;
        HandX := Side * 6;
        HandY := -28;
      end
      else
      begin
        ElbowX := Side * 24;
        ElbowY := -28;
        HandX := Side * 19;
        HandY := -38;
      end;

    apArmsUp:
      begin
        ElbowX := Side * 23;
        ElbowY := -43;
        HandX := Side * 17;
        HandY := -56;
      end;
  end;
end;

procedure TFMain.DrawApeModern(Bmp: TBitmap32; ApeType: Integer; Pose: TApePose; ThrowDir: Integer);
var
  AOX, AOY: Single;
  FurColor, FurHighlight, SkinColor, ChestColor, SilverColor: TColor32;
  BrowColor, NoseColor, DarkColor, MuzzleColor: TColor32;
  Side: Integer;
  ElbowX, ElbowY, HandX, HandY: Single;
  PXX, PYY: Single;
begin
  AOX := 55;
  AOY := 106;

  // Colori per tipo gorilla
  if ApeType = 1 then
  begin
    // Silverback
    FurColor := RGB32(30, 29, 33);
    FurHighlight := RGB32(96, 96, 104);
    SkinColor := RGB32(46, 45, 51);
    ChestColor := RGB32(66, 65, 74);
    SilverColor := RGB32(140, 140, 146);
  end
  else
  begin
    // Western Lowland
    FurColor := RGB32(58, 48, 43);
    FurHighlight := RGB32(100, 84, 72);
    SkinColor := RGB32(42, 39, 43);
    ChestColor := RGB32(62, 58, 64);
    SilverColor := RGB32(128, 66, 38);
  end;

  BrowColor := RGB32(26, 25, 29);
  NoseColor := RGB32(64, 62, 70);
  DarkColor := RGB32(12, 12, 14);
  MuzzleColor := RGB32(55, 53, 60);

  // Gambe
  for Side := -1 to 1 do
  begin
    if Side = 0 then Continue;
    // Highlight
    FillEllipse(Bmp, AOX + (Side * 7 - 0.7) * APS, AOY + (-9 - 0.7) * APS, 6.5 * APS, 7 * APS, FurHighlight);
    FillEllipse(Bmp, AOX + Side * 7 * APS, AOY + (-9) * APS, 6.5 * APS, 7 * APS, FurColor);

    FillEllipse(Bmp, AOX + (Side * 8.5 - 0.7) * APS, AOY + (-4 - 0.7) * APS, 5 * APS, 4 * APS, FurHighlight);
    FillEllipse(Bmp, AOX + Side * 8.5 * APS, AOY + (-4) * APS, 5 * APS, 4 * APS, FurColor);

    // Piedi
    FillEllipse(Bmp, AOX + Side * 9.5 * APS, AOY + (-1.2) * APS, 6 * APS, 2 * APS, SkinColor);
  end;

  // Pancia
  FillEllipse(Bmp, AOX + (-0.7) * APS, AOY + (-17 - 0.7) * APS, 12 * APS, 9 * APS, FurHighlight);
  FillEllipse(Bmp, AOX, AOY + (-17) * APS, 12 * APS, 9 * APS, FurColor);

  // Petto grande
  FillEllipse(Bmp, AOX + (-0.7) * APS, AOY + (-27 - 0.7) * APS, 15.5 * APS, 11 * APS, FurHighlight);
  FillEllipse(Bmp, AOX, AOY + (-27) * APS, 15.5 * APS, 11 * APS, FurColor);

  // Spalle
  for Side := -1 to 1 do
  begin
    if Side = 0 then Continue;
    FillEllipse(Bmp, AOX + (Side * 12 - 0.7) * APS, AOY + (-31.5 - 0.7) * APS, 9 * APS, 7 * APS, FurHighlight);
    FillEllipse(Bmp, AOX + Side * 12 * APS, AOY + (-31.5) * APS, 9 * APS, 7 * APS, FurColor);
  end;

  // Collo
  FillEllipse(Bmp, AOX + (-0.7) * APS, AOY + (-35.5 - 0.7) * APS, 10 * APS, 6 * APS, FurHighlight);
  FillEllipse(Bmp, AOX, AOY + (-35.5) * APS, 10 * APS, 6 * APS, FurColor);

  // Petto interno
  for Side := -1 to 1 do
  begin
    if Side = 0 then Continue;
    FillEllipse(Bmp, AOX + Side * 5 * APS, AOY + (-28) * APS, 5.5 * APS, 4 * APS, ChestColor);
  end;

  // Braccia
  for Side := -1 to 1 do
  begin
    if Side = 0 then Continue;
    GetArmPosition(Pose, Side, ThrowDir, ElbowX, ElbowY, HandX, HandY);

    // Braccio superiore
    DrawLimb(Bmp, Side * 16, -32, ElbowX, ElbowY, 5.6, 4.6, FurColor, FurHighlight, AOX, AOY);
    // Avambraccio
    DrawLimb(Bmp, ElbowX, ElbowY, HandX, HandY, 4.6, 4, FurColor, FurHighlight, AOX, AOY);
    // Mano
    FillEllipse(Bmp, AOX + HandX * APS, AOY + HandY * APS, 3.8 * APS, 3.2 * APS, SkinColor);

    // Banana nella mano durante wind-up
    if (Pose = apWindUp) and (Side = ThrowDir) then
      FillEllipse(Bmp, AOX + HandX * APS, AOY + (HandY - 3.5) * APS, 1.3 * APS, 3.2 * APS, RGB32(250, 220, 60));
  end;

  // Testa
  FillEllipse(Bmp, AOX + (-0.7) * APS, AOY + (-42 - 0.7) * APS, 8 * APS, 8 * APS, FurHighlight);
  FillEllipse(Bmp, AOX, AOY + (-42) * APS, 8 * APS, 8 * APS, FurColor);

  // Cresta
  FillEllipse(Bmp, AOX + (-0.7) * APS, AOY + (-47.5 - 0.7) * APS, 5.2 * APS, 4 * APS, FurHighlight);
  FillEllipse(Bmp, AOX, AOY + (-47.5) * APS, 5.2 * APS, 4 * APS, FurColor);

  // Cappuccio colorato (solo Western Lowland)
  if ApeType = 2 then
    FillEllipse(Bmp, AOX, AOY + (-47.8) * APS, 4.6 * APS, 3.2 * APS, SilverColor);

  // Faccia
  FillEllipse(Bmp, AOX, AOY + (-40.3) * APS, 6.3 * APS, 5.6 * APS, SkinColor);

  // Sopracciglia
  FillEllipse(Bmp, AOX, AOY + (-43.4) * APS, 6.9 * APS, 1.7 * APS, BrowColor);

  // Occhi
  for Side := -1 to 1 do
  begin
    if Side = 0 then Continue;
    PXX := AOX + Side * 2.6 * APS;
    PYY := AOY - 41.6 * APS;
    Bmp.FillRectS(Round(PXX - 1), Round(PYY), Round(PXX + 2), Round(PYY + 2), RGB32(78, 46, 22));
    Bmp.PixelS[Round(PXX), Round(PYY)] := RGB32(190, 170, 140);
  end;

  // Naso
  FillEllipse(Bmp, AOX, AOY + (-39.3) * APS, 3.3 * APS, 1.9 * APS, NoseColor);

  // Narici
  for Side := -1 to 1 do
  begin
    if Side = 0 then Continue;
    Bmp.PixelS[Round(AOX + Side * 1.4 * APS), Round(AOY - 38.9 * APS)] := DarkColor;
    Bmp.PixelS[Round(AOX + Side * 1.4 * APS + Side), Round(AOY - 38.9 * APS)] := DarkColor;
  end;

  // Muso
  FillEllipse(Bmp, AOX, AOY + (-36.6) * APS, 4.7 * APS, 2.3 * APS, MuzzleColor);

  // Bocca (aperta se ruggisce)
  if Pose >= apChest1 then
  begin
    FillEllipse(Bmp, AOX, AOY + (-36.3) * APS, 2.8 * APS, 1.6 * APS, DarkColor);
    Bmp.HorzLineS(Round(AOX - 2.5 * APS), Round(AOY - 37.6 * APS), Round(AOX + 2.5 * APS), RGB32(215, 205, 180));
  end
  else
    Bmp.HorzLineS(Round(AOX - 3 * APS), Round(AOY - 36.2 * APS), Round(AOX + 3 * APS), DarkColor);
end;

procedure TFMain.DrawApeClassic(Bmp: TBitmap32; Pose: TApePose; ThrowDir: Integer);
const
  PixApeData: array[0..15] of string = (
    '......XXXX......',
    '.....XXXXXX.....',
    '.....XEXXEX.....',
    '.....XFFFFX.....',
    '......FDDF......',
    '....XXXXXXXX....',
    '...XXXXXXXXXX...',
    '...XXDXXXXDXX...',
    '...XXXDDDDXXX...',
    '....XXXXXXXX....',
    '....XXXXXXXX....',
    '.....XXXXXX.....',
    '.....XXXXXX.....',
    '.....XX..XX.....',
    '....XXX..XXX....',
    '....XXX..XXX....'
  );
var
  PX0, PY0: Integer;
  FurColor: TColor32;
  Row, Col, R, C: Integer;
  Ch: Char;
  CellColor: TColor32;
  ArmCol, ArmUp, AR1, AR2: Integer;
  Side: Integer;
begin
  PX0 := 55 - 32;  // Centro a 55, sprite 64 pixel largo
  PY0 := 106 - 63;

  FurColor := RGB32(224, 140, 56);

  // Disegna corpo
  for R := 0 to 15 do
  begin
    for C := 0 to 15 do
    begin
      Ch := PixApeData[R][C + 1];
      if Ch <> '.' then
      begin
        case Ch of
          'X': CellColor := FurColor;
          'F': CellColor := RGB32(255, 200, 140);
          'E': CellColor := RGB32(0, 0, 0);
          'D': CellColor := RGB32(120, 60, 20);
        else
          CellColor := FurColor;
        end;
        Bmp.FillRectS(PX0 + C * 4, PY0 + R * 4, PX0 + C * 4 + 4, PY0 + R * 4 + 4, CellColor);
      end;
    end;
  end;

  // Braccia
  for Side := -1 to 1 do
  begin
    if Side = 0 then Continue;

    if Side = -1 then
      ArmCol := 1
    else
      ArmCol := 13;

    ArmUp := 0;
    case Pose of
      apWindUp, apThrowing:
        if Side = ThrowDir then ArmUp := 1;
      apChest1:
        if Side = -1 then ArmUp := 1;
      apChest2:
        if Side = 1 then ArmUp := 1;
      apArmsUp:
        ArmUp := 1;
    end;

    if ArmUp = 1 then
    begin
      AR1 := 0;
      AR2 := 6;
    end
    else
    begin
      AR1 := 6;
      AR2 := 12;
    end;

    Bmp.FillRectS(PX0 + ArmCol * 4, PY0 + AR1 * 4, PX0 + ArmCol * 4 + 8, PY0 + AR2 * 4 + 4, FurColor);

    // Banana nella mano
    if (Pose = apWindUp) and (Side = ThrowDir) then
      Bmp.FillRectS(PX0 + ArmCol * 4 + 2, PY0 - 7, PX0 + ArmCol * 4 + 6, PY0, RGB32(255, 255, 85));
  end;
end;

procedure TFMain.NewGame;
var
  GravValues: array[1..4] of Single;
begin
  GravValues[1] := GRAV_EARTH;
  GravValues[2] := GRAV_MOON;
  GravValues[3] := GRAV_MARS;
  GravValues[4] := GRAV_JUPITER;

  FApe[1].Score := 0;
  FApe[2].Score := 0;
  FApe[1].Name := 'PLAYER 1';
  FApe[1].IsCPU := False;

  if FNumPlayers = 1 then
  begin
    FApe[2].Name := 'CPU';
    FApe[2].IsCPU := True;
  end
  else
  begin
    FApe[2].Name := 'PLAYER 2';
    FApe[2].IsCPU := False;
  end;

  FGravity := GravValues[FGravityIndex] * 37.5;
  FStarter := 2;

  NewRound;
end;

procedure TFMain.NewRound;
begin
  NewCity;

  FApe[1].Alive := True;
  FApe[2].Alive := True;
  FApe[1].Pose := apStanding;
  FApe[2].Pose := apStanding;
  FApe[1].CPUThrowCount := 0;
  FApe[2].CPUThrowCount := 0;
  FApe[1].Angle := 45;
  FApe[2].Angle := 45;
  FApe[1].Power := Round(55 * Sqrt(GRAV_EARTH / (FGravity / 37.5)));
  FApe[2].Power := FApe[1].Power;

  FStarter := 3 - FStarter;
  FCurrentPlayer := FStarter;

  FAnimFrame := 0;
  FAnimTimer := 40;
  FGameState := gsPlaying;
end;

procedure TFMain.DrawScene;
var
  ApeIdx, ApeType: Integer;
  Bmp: TBitmap32;
  DstX, DstY: Integer;
begin
  // Disegna cielo
  FSkyBmp.DrawTo(pbFondo.Buffer, 0, 0);

  // Disegna città (DrawMode dmBlend usa l'alpha channel)
  FCityBmp.DrawMode := dmBlend;
  FCityBmp.DrawTo(pbFondo.Buffer, 0, 0);

  // Disegna gorilla
  for ApeIdx := 1 to 2 do
  begin
    if FApe[ApeIdx].Alive then
    begin
      if FLookStyle = lsModern then
        ApeType := ApeIdx
      else
        ApeType := ApeIdx + 2;

      Bmp := FApeBmps[ApeType, FApe[ApeIdx].Pose];
      DstX := Round(FApe[ApeIdx].X) - 55;
      DstY := Round(FApe[ApeIdx].Y) - 106;

      Bmp.DrawMode := dmBlend;
      Bmp.DrawTo(pbFondo.Buffer, DstX, DstY);
    end;
  end;
end;

procedure TFMain.DrawHUD;
var
  T: string;
  TW: Integer;
begin
  // Barra superiore semitrasparente
  pbFondo.Buffer.FillRectS(0, 0, FScrWidth, 20, RGB32(0, 0, 0, 150));

  if FApe[1].Name <> '' then
  begin
    // Punteggi
    T := FApe[1].Name + ': ' + IntToStr(FApe[1].Score);
    pbFondo.Buffer.RenderText(8, 2, T, RGB32(255, 255, 255));

    T := FApe[2].Name + ': ' + IntToStr(FApe[2].Score);
    TW := pbFondo.Buffer.TextWidth(T);
    pbFondo.Buffer.RenderText(FScrWidth - 8 - TW, 2, T, RGB32(255, 255, 255));

    // Info centro
    T := 'FIRST TO ' + IntToStr(FTargetScore) + '  -  ' + GetGravityName;
    TW := pbFondo.Buffer.TextWidth(T);
    pbFondo.Buffer.RenderText((FScrWidth - TW) div 2, 2, T, RGB32(170, 175, 200));
  end;

  // Mostra angolo e potenza durante mira
  if FShowAim then
  begin
    T := 'ANGLE ' + IntToStr(Round(FApe[FCurrentPlayer].Angle)) + '°  POWER ' + IntToStr(Round(FApe[FCurrentPlayer].Power));
    if FCurrentPlayer = 1 then
      pbFondo.Buffer.RenderText(8, 24, T, RGB32(255, 230, 80))
    else
    begin
      TW := pbFondo.Buffer.TextWidth(T);
      pbFondo.Buffer.RenderText(FScrWidth - 8 - TW, 24, T, RGB32(255, 230, 80));
    end;
  end;

  // Indicatore vento
  pbFondo.Buffer.FillRectS(230, 452, 410, 476, RGB32(0, 0, 0, 150));
  pbFondo.Buffer.RenderText(238, 456, 'WIND', RGB32(255, 255, 255));

  if FWind = 0 then
    pbFondo.Buffer.RenderText(325, 456, 'CALM', RGB32(255, 255, 255))
  else
  begin
    // Barra vento
    pbFondo.Buffer.FillRectS(345, 463, 345 + Round(FWind * 4.5), 466, RGB32(120, 220, 255));
    // Freccia
    if FWind > 0 then
    begin
      pbFondo.Buffer.LineS(345 + Round(FWind * 4.5), 464, 345 + Round(FWind * 4.5) - 7, 458, RGB32(120, 220, 255));
      pbFondo.Buffer.LineS(345 + Round(FWind * 4.5), 464, 345 + Round(FWind * 4.5) - 7, 470, RGB32(120, 220, 255));
    end
    else
    begin
      pbFondo.Buffer.LineS(345 + Round(FWind * 4.5), 464, 345 + Round(FWind * 4.5) + 7, 458, RGB32(120, 220, 255));
      pbFondo.Buffer.LineS(345 + Round(FWind * 4.5), 464, 345 + Round(FWind * 4.5) + 7, 470, RGB32(120, 220, 255));
    end;
  end;
end;

procedure TFMain.DrawAim;
var
  Dir: Integer;
  AX0, AY0, ALen: Single;
  K: Integer;
  DD, FCX, FCY, FR: Single;
begin
  if FCurrentPlayer = 1 then
    Dir := 1
  else
    Dir := -1;

  AX0 := FApe[FCurrentPlayer].X + Dir * 20 * APS;
  AY0 := FApe[FCurrentPlayer].Y - 48 * APS;
  ALen := 25 + FApe[FCurrentPlayer].Power * 0.55;

  for K := 1 to 8 do
  begin
    DD := ALen * K / 8;
    FCX := AX0 + Cos(FApe[FCurrentPlayer].Angle * DEG) * DD * Dir;
    FCY := AY0 - Sin(FApe[FCurrentPlayer].Angle * DEG) * DD;
    FR := 1.2 + K * 0.15;
    FillCircle(pbFondo.Buffer, FCX, FCY, FR, RGB32(255, 255, 255));
  end;
end;

procedure TFMain.DrawBanana(X, Y, Spin: Single);
var
  BCX, BCY: Single;
  K: Integer;
  BA, FCX, FCY, FR: Single;
  BananaColor: TColor32;
begin
  if FLookStyle = lsClassic then
  begin
    // Classico: tre blocchi gialli
    for K := -1 to 1 do
    begin
      BA := Spin + K * 0.8;
      FCX := X - Cos(Spin) * 3 + Cos(BA) * 4;
      FCY := Y - Sin(Spin) * 3 + Sin(BA) * 4;
      pbFondo.Buffer.FillRectS(Round(FCX - 1), Round(FCY - 1), Round(FCX + 2), Round(FCY + 2), RGB32(255, 255, 85));
    end;
  end
  else
  begin
    // Moderno: banana curva
    BCX := X - Cos(Spin) * 5;
    BCY := Y - Sin(Spin) * 5;

    for K := -3 to 3 do
    begin
      BA := Spin + K * 0.3;
      FCX := BCX + Cos(BA) * 7;
      FCY := BCY + Sin(BA) * 7;
      FR := 2.4 - Abs(K) * 0.4;

      if Abs(K) = 3 then
        BananaColor := RGB32(110, 80, 30)
      else
        BananaColor := RGB32(250, 220, 60);

      FillCircle(pbFondo.Buffer, FCX, FCY, FR, BananaColor);
    end;
  end;
end;

procedure TFMain.DrawMenu;
var
  MI, MYP: Integer;
  T: string;
  TW: Integer;
  ItemColor, SelectedColor, ArrowColor: TColor32;
begin
  // Box menu
  pbFondo.Buffer.FillRectS(140, 112, 500, 410, RGB32(0, 0, 20, 190));

  // Titolo
  T := 'ROOF KINGS';
  TW := pbFondo.Buffer.TextWidth(T);
  pbFondo.Buffer.RenderText((FScrWidth - TW) div 2 + 3, 33, T, RGB32(0, 0, 0));
  pbFondo.Buffer.RenderText((FScrWidth - TW) div 2, 30, T, RGB32(255, 220, 60));

  // Sottotitolo
  T := 'BY ROB RICE';
  TW := pbFondo.Buffer.TextWidth(T);
  pbFondo.Buffer.RenderText((FScrWidth - TW) div 2, 55, T, RGB32(255, 255, 255));

  // Delphi port credit
  T := 'DELPHI PORT';
  TW := pbFondo.Buffer.TextWidth(T);
  pbFondo.Buffer.RenderText((FScrWidth - TW) div 2, 70, T, RGB32(150, 150, 180));

  SelectedColor := RGB32(255, 230, 80);
  ItemColor := RGB32(200, 205, 230);
  ArrowColor := RGB32(255, 255, 255);

  for MI := 1 to 9 do
  begin
    MYP := 124 + (MI - 1) * 28;

    if MI = FMenuSelection then
    begin
      pbFondo.Buffer.RenderText(156, MYP, '>', ArrowColor);
      pbFondo.Buffer.RenderText(176, MYP, GetMenuItemText(MI), SelectedColor);
    end
    else
    begin
      // Grigio per CPU skill quando 2 player
      if (MI = 3) and (FNumPlayers = 2) then
        pbFondo.Buffer.RenderText(176, MYP, GetMenuItemText(MI), RGB32(110, 110, 130))
      else
        pbFondo.Buffer.RenderText(176, MYP, GetMenuItemText(MI), ItemColor);
    end;
  end;

  // Istruzioni
  T := 'UP/DOWN CHOOSE   LEFT/RIGHT CHANGE   ENTER SELECT';
  TW := pbFondo.Buffer.TextWidth(T);
  pbFondo.Buffer.RenderText((FScrWidth - TW) div 2, 384, T, RGB32(160, 165, 200));
end;

function TFMain.GetMenuItemText(Index: Integer): string;
begin
  case Index of
    1: Result := 'PLAY!';
    2: if FNumPlayers = 1 then
         Result := 'PLAYERS:    < 1 PLAYER VS CPU >'
       else
         Result := 'PLAYERS:    < 2 PLAYERS >';
    3: Result := 'CPU:        < ' + GetSkillName + ' >';
    4: Result := 'FIRST TO:   < ' + IntToStr(FTargetScore) + ' >';
    5: Result := 'GRAVITY:    < ' + GetGravityName + ' >';
    6: if FLookStyle = lsModern then
         Result := 'LOOK:       < MODERN >'
       else
         Result := 'LOOK:       < CLASSIC >';
    7: Result := 'RESOLUTION: < ' + Resolutions[FResolutionIndex].Name + ' >';
    8: Result := 'HOW TO PLAY';
    9: Result := 'EXIT';
  else
    Result := '';
  end;
end;

function TFMain.GetGravityName: string;
begin
  case FGravityIndex of
    1: Result := 'EARTH';
    2: Result := 'THE MOON';
    3: Result := 'MARS';
    4: Result := 'JUPITER';
  else
    Result := 'EARTH';
  end;
end;

function TFMain.GetSkillName: string;
begin
  case FSkillLevel of
    1: Result := 'EASY';
    2: Result := 'MEDIUM';
    3: Result := 'HARD';
  else
    Result := 'MEDIUM';
  end;
end;

procedure TFMain.DrawHowTo;
begin
  pbFondo.Buffer.FillRectS(30, 30, 610, 450, RGB32(0, 0, 30, 235));
  pbFondo.Buffer.FrameRectS(30, 30, 610, 450, RGB32(255, 220, 60));

  pbFondo.Buffer.RenderText(50, 45, 'HOW TO PLAY', RGB32(255, 220, 60));

  pbFondo.Buffer.RenderText(50, 80, 'TWO GORILLAS, ONE CITY, A LOT OF BANANAS. TAKE TURNS THROWING.', RGB32(230, 230, 240));
  pbFondo.Buffer.RenderText(50, 100, 'HIT THE OTHER APE TO SCORE A POINT.', RGB32(230, 230, 240));

  pbFondo.Buffer.RenderText(50, 135, 'UP/DOWN    POWER (HOLD IT DOWN TO GO FASTER)', RGB32(255, 255, 255));
  pbFondo.Buffer.RenderText(50, 155, 'LEFT/RIGHT TILT THE AIM (0 IS FLAT, 90 IS UP)', RGB32(255, 255, 255));
  pbFondo.Buffer.RenderText(50, 175, 'ENTER      THROW', RGB32(255, 255, 255));
  pbFondo.Buffer.RenderText(50, 195, 'ESC        QUIT THE GAME', RGB32(255, 255, 255));

  pbFondo.Buffer.RenderText(50, 230, 'WATCH THE WIND AT THE BOTTOM OF THE SCREEN. IT PUSHES', RGB32(230, 230, 240));
  pbFondo.Buffer.RenderText(50, 250, 'THE BANANA. A LITTLE ARROW AT THE TOP SHOWS A BANANA', RGB32(230, 230, 240));
  pbFondo.Buffer.RenderText(50, 270, 'THAT WENT UP OFF THE SCREEN.', RGB32(230, 230, 240));

  pbFondo.Buffer.RenderText(50, 305, 'BANANAS BLOW HOLES IN BUILDINGS. KNOCK THE ROOF OUT FROM', RGB32(230, 230, 240));
  pbFondo.Buffer.RenderText(50, 325, 'UNDER AN APE AND DOWN HE GOES. DO NOT HIT YOURSELF.', RGB32(230, 230, 240));

  pbFondo.Buffer.RenderText(50, 360, 'THE BLACK ONE IS A SILVERBACK. THE BROWN ONE WITH THE', RGB32(230, 230, 240));
  pbFondo.Buffer.RenderText(50, 380, 'RUSTY CAP IS A WESTERN LOWLAND GORILLA.', RGB32(230, 230, 240));

  pbFondo.Buffer.RenderText(50, 420, 'PRESS ANY KEY', RGB32(160, 165, 200));
end;

procedure TFMain.DrawAskQuit;
var
  T: string;
  TW: Integer;
begin
  pbFondo.Buffer.FillRectS(180, 200, 460, 260, RGB32(0, 0, 0, 220));
  pbFondo.Buffer.FrameRectS(180, 200, 460, 260, RGB32(255, 220, 60));

  T := 'QUIT THIS GAME?   Y / N';
  TW := pbFondo.Buffer.TextWidth(T);
  pbFondo.Buffer.RenderText((FScrWidth - TW) div 2, 222, T, RGB32(255, 255, 255));
end;

procedure TFMain.DrawVictory;
var
  T: string;
  TW: Integer;
begin
  T := FApe[FWinner].Name + ' SCORES!';
  TW := pbFondo.Buffer.TextWidth(T);
  pbFondo.Buffer.RenderText((FScrWidth - TW) div 2 + 3, 123, T, RGB32(0, 0, 0));
  pbFondo.Buffer.RenderText((FScrWidth - TW) div 2, 120, T, RGB32(255, 220, 60));
end;

procedure TFMain.DrawGameOver;
var
  T, T2: string;
  TW: Integer;
begin
  pbFondo.Buffer.FillRectS(150, 110, 490, 250, RGB32(0, 0, 20, 200));

  T := FApe[FWinner].Name + ' WINS!';
  TW := pbFondo.Buffer.TextWidth(T);
  pbFondo.Buffer.RenderText((FScrWidth - TW) div 2, 130, T, RGB32(255, 220, 60));

  T2 := IntToStr(FApe[FWinner].Score) + ' TO ' + IntToStr(FApe[3 - FWinner].Score);
  TW := pbFondo.Buffer.TextWidth(T2);
  pbFondo.Buffer.RenderText((FScrWidth - TW) div 2, 190, T2, RGB32(255, 255, 255));

  pbFondo.Buffer.RenderText(260, 220, 'PRESS ENTER', RGB32(160, 165, 200));
end;

procedure TFMain.DrawRoundStart;
var
  T: string;
  TW: Integer;
begin
  T := FApe[FCurrentPlayer].Name + ' FIRST';
  TW := pbFondo.Buffer.TextWidth(T);
  pbFondo.Buffer.RenderText((FScrWidth - TW) div 2 + 3, 123, T, RGB32(0, 0, 0));
  pbFondo.Buffer.RenderText((FScrWidth - TW) div 2, 120, T, RGB32(255, 255, 255));
end;

function TFMain.IsSolidAt(X, Y: Single): Boolean;
var
  IX, IY: Integer;
begin
  Result := False;
  if (X < 0) or (X >= FScrWidth) or (Y < 0) or (Y >= FScrHeight) then
    Exit;

  IX := Trunc(X / 4);
  IY := Trunc(Y / 4);

  if (IX >= 0) and (IX < FSolidWidth) and (IY >= 0) and (IY < FSolidHeight) then
    Result := FSolid[IX][IY];
end;

procedure TFMain.SimulateThrow(Angle, Power: Single; CheckBuildings: Boolean; var ResultCode: Integer; var EndX: Single);
var
  Dir: Integer;
  XS, YS, VXS, VYS, TS: Single;
  OpponentIdx: Integer;
  TargetY: Single;
begin
  if FCurrentPlayer = 1 then
    Dir := 1
  else
    Dir := -1;

  OpponentIdx := 3 - FCurrentPlayer;

  XS := FApe[FCurrentPlayer].X + Dir * 31 * APS;
  YS := FApe[FCurrentPlayer].Y - 50 * APS;
  VXS := Power * VK * Cos(Angle * DEG) * Dir;
  VYS := -Power * VK * Sin(Angle * DEG);
  TS := 0;
  TargetY := FApe[OpponentIdx].Y - 30 * APS;
  ResultCode := 0;

  while True do
  begin
    TS := TS + SDT;
    VXS := VXS + FWind * WK * SDT;
    VYS := VYS + FGravity * SDT;
    XS := XS + VXS * SDT;
    YS := YS + VYS * SDT;

    if (XS < -20) or (XS > FScrWidth + 20) or (YS > FScrHeight) or (TS > 20) then
    begin
      ResultCode := 4;  // Off screen
      Break;
    end;

    // Hit opponent?
    if (Abs(XS - FApe[OpponentIdx].X) < 24) and
       (YS > FApe[OpponentIdx].Y - 66) and
       (YS < FApe[OpponentIdx].Y + 2) then
    begin
      ResultCode := 2;  // Hit ape
      Break;
    end;

    if CheckBuildings then
    begin
      if IsSolidAt(XS, YS) then
      begin
        ResultCode := 1;  // Hit building
        Break;
      end;
    end
    else
    begin
      // Simple check: passed target Y level while falling
      if (VYS > 0) and (YS >= TargetY) then
      begin
        ResultCode := 5;
        Break;
      end;
    end;
  end;

  EndX := XS;
end;

procedure TFMain.UpdateCPUAim;
const
  CPUAngles: array[1..9] of Single = (45, 55, 35, 62, 40, 50, 68, 30, 75);
var
  Dir: Integer;
  OpponentIdx: Integer;
  BestAngle, BestPower: Single;
  LoBestAngle: Single;
  CI: Integer;
  SA, SV, Lo, Hi: Single;
  ResultCode: Integer;
  EndX: Single;
  BI: Integer;
  ErrPercent, TA, TV: Single;
  ErrBase, ErrDecay: Single;
begin
  if not FCPUAiming then
  begin
    // Inizia calcolo
    FCPUAiming := True;
    FCPUAnimFrame := 0;

    if FCurrentPlayer = 1 then
      Dir := 1
    else
      Dir := -1;

    OpponentIdx := 3 - FCurrentPlayer;
    BestAngle := 45;
    BestPower := 200;
    LoBestAngle := 0;

    // Prova vari angoli
    for CI := 1 to 9 do
    begin
      SA := CPUAngles[CI];
      Lo := 1;
      Hi := 200;

      // Test con potenza massima
      SV := Hi;
      SimulateThrow(SA, SV, False, ResultCode, EndX);

      if (Dir * (EndX - FApe[OpponentIdx].X) >= 0) or (ResultCode = 2) then
      begin
        // Binary search per trovare potenza giusta
        for BI := 1 to 13 do
        begin
          SV := (Lo + Hi) / 2;
          SimulateThrow(SA, SV, False, ResultCode, EndX);

          if ResultCode = 2 then
            Break;

          if Dir * (EndX - FApe[OpponentIdx].X) < 0 then
            Lo := SV
          else
            Hi := SV;
        end;

        // Verifica con edifici
        SimulateThrow(SA, SV, True, ResultCode, EndX);

        if ResultCode = 2 then
        begin
          BestAngle := SA;
          BestPower := SV;
          Break;
        end;

        if SA > LoBestAngle then
        begin
          LoBestAngle := SA;
          BestAngle := SA;
          BestPower := SV;
        end;
      end;
    end;

    // Aggiungi errore basato su difficoltà
    case FSkillLevel of
      1: begin ErrBase := SKILL_EASY_ERR; ErrDecay := SKILL_EASY_DECAY; end;
      2: begin ErrBase := SKILL_MEDIUM_ERR; ErrDecay := SKILL_MEDIUM_DECAY; end;
      3: begin ErrBase := SKILL_HARD_ERR; ErrDecay := SKILL_HARD_DECAY; end;
    else
      begin ErrBase := SKILL_MEDIUM_ERR; ErrDecay := SKILL_MEDIUM_DECAY; end;
    end;

    ErrPercent := ErrBase * Power(ErrDecay, FApe[FCurrentPlayer].CPUThrowCount);
    Inc(FApe[FCurrentPlayer].CPUThrowCount);

    TA := BestAngle + (Random * 2 - 1) * ErrPercent * 30;
    TV := BestPower * (1 + (Random * 2 - 1) * ErrPercent);

    TA := Max(0, Min(180, TA));
    TV := Max(1, Min(200, TV));

    FCPUTargetAngle := TA;
    FCPUTargetPower := TV;
  end;

  // Animazione mira
  Inc(FCPUAnimFrame);

  if FCPUAnimFrame <= 24 then
  begin
    // Interpola verso target
    FApe[FCurrentPlayer].Angle := FApe[FCurrentPlayer].Angle +
      (FCPUTargetAngle - FApe[FCurrentPlayer].Angle) / (25 - FCPUAnimFrame);
    FApe[FCurrentPlayer].Power := FApe[FCurrentPlayer].Power +
      (FCPUTargetPower - FApe[FCurrentPlayer].Power) / (25 - FCPUAnimFrame);
  end
  else
  begin
    // Fine animazione, lancia
    FCPUAiming := False;
    FShowAim := False;
    StartThrow;
  end;
end;

procedure TFMain.UpdateAiming;
var
  Dir: Integer;
  Step: Integer;
begin
  if FCurrentPlayer = 1 then
    Dir := 1
  else
    Dir := -1;

  Step := 1;
  if FKeyRepeatCount > 15 then Step := 2;
  if FKeyRepeatCount > 35 then Step := 5;

  if VK_UP in FKeysDown then
  begin
    FApe[FCurrentPlayer].Power := FApe[FCurrentPlayer].Power + Step;
    Inc(FKeyRepeatCount);
  end;

  if VK_DOWN in FKeysDown then
  begin
    FApe[FCurrentPlayer].Power := FApe[FCurrentPlayer].Power - Step;
    Inc(FKeyRepeatCount);
  end;

  if VK_LEFT in FKeysDown then
  begin
    FApe[FCurrentPlayer].Angle := FApe[FCurrentPlayer].Angle + Step * Dir;
    Inc(FKeyRepeatCount);
  end;

  if VK_RIGHT in FKeysDown then
  begin
    FApe[FCurrentPlayer].Angle := FApe[FCurrentPlayer].Angle - Step * Dir;
    Inc(FKeyRepeatCount);
  end;

  // Limiti
  FApe[FCurrentPlayer].Angle := Max(0, Min(180, FApe[FCurrentPlayer].Angle));
  FApe[FCurrentPlayer].Power := Max(1, Min(200, FApe[FCurrentPlayer].Power));
end;

procedure TFMain.StartThrow;
var
  Dir: Integer;
begin
  if FCurrentPlayer = 1 then
    Dir := 1
  else
    Dir := -1;

  FApe[FCurrentPlayer].Pose := apThrowing;
  FAnimFrame := 0;

  FBananaX := FApe[FCurrentPlayer].X + Dir * 31 * APS;
  FBananaY := FApe[FCurrentPlayer].Y - 50 * APS;
  FBananaVX := FApe[FCurrentPlayer].Power * VK * Cos(FApe[FCurrentPlayer].Angle * DEG) * Dir;
  FBananaVY := -FApe[FCurrentPlayer].Power * VK * Sin(FApe[FCurrentPlayer].Angle * DEG);
  FBananaSpin := 0;
  FBananaFlightTime := 0;
  FThrowResult := 0;
  FHitApe := 0;

  FGameState := gsThrowing;
end;

procedure TFMain.UpdateThrowing;
var
  SubStep: Integer;
  HA: Integer;
begin
  // Animazione wind-up iniziale
  if FAnimFrame < 7 then
  begin
    FApe[FCurrentPlayer].Pose := apWindUp;
    Inc(FAnimFrame);
    Exit;
  end;

  FApe[FCurrentPlayer].Pose := apThrowing;

  // Simulazione banana (4 substeps per frame)
  for SubStep := 1 to 4 do
  begin
    FBananaFlightTime := FBananaFlightTime + SDT;
    FBananaVX := FBananaVX + FWind * WK * SDT;
    FBananaVY := FBananaVY + FGravity * SDT;
    FBananaX := FBananaX + FBananaVX * SDT;
    FBananaY := FBananaY + FBananaVY * SDT;

    // Fuori schermo?
    if (FBananaX < -20) or (FBananaX > FScrWidth + 20) or (FBananaY > FScrHeight) then
    begin
      FThrowResult := 4;
      Break;
    end;

    // Colpisce gorilla?
    for HA := 1 to 2 do
    begin
      if FApe[HA].Alive and ((HA <> FCurrentPlayer) or (FBananaFlightTime > 0.4)) then
      begin
        if (Abs(FBananaX - FApe[HA].X) < 24) and
           (FBananaY > FApe[HA].Y - 66) and
           (FBananaY < FApe[HA].Y + 2) then
        begin
          FThrowResult := 2;
          FHitApe := HA;
          Break;
        end;
      end;
    end;

    if FThrowResult > 0 then Break;

    // Colpisce edificio?
    if IsSolidAt(FBananaX, FBananaY) then
    begin
      FThrowResult := 1;
      Break;
    end;
  end;

  if FBananaFlightTime > 0.3 then
    FApe[FCurrentPlayer].Pose := apStanding;

  FBananaSpin := FBananaSpin + (1 - 2 * Ord(FCurrentPlayer = 2)) * 0.45;

  // Gestione risultato
  if FThrowResult > 0 then
  begin
    FApe[FCurrentPlayer].Pose := apStanding;

    if FThrowResult = 1 then
    begin
      // Esplosione su edificio
      DoExplosion(FBananaX, FBananaY, 20);

      // Troppo vicino a un gorilla conta come hit
      if FHitApe = 0 then
      begin
        for HA := 1 to 2 do
        begin
          if FApe[HA].Alive then
          begin
            if Sqrt(Sqr(FBananaX - FApe[HA].X) + Sqr(FBananaY - (FApe[HA].Y - 30 * APS))) < 32 then
            begin
              FHitApe := HA;
              Break;
            end;
          end;
        end;
      end;

      if FHitApe > 0 then
      begin
        // Colpito da esplosione
        FApe[FHitApe].Alive := False;
        DoExplosion(FApe[FHitApe].X, FApe[FHitApe].Y - 30 * APS, 40);
      end;

      CheckApeDrop;
    end
    else if FThrowResult = 2 then
    begin
      // Hit diretto
      FApe[FHitApe].Alive := False;
      DoExplosion(FApe[FHitApe].X, FApe[FHitApe].Y - 30 * APS, 40);
      CheckApeDrop;
    end;

    // Prossimo turno o vittoria
    if FHitApe > 0 then
    begin
      FWinner := 3 - FHitApe;
      FApe[FWinner].Score := FApe[FWinner].Score + 1;
      FAnimFrame := 0;
      FGameState := gsVictory;
    end
    else
    begin
      // Cambio turno
      FCurrentPlayer := 3 - FCurrentPlayer;
      FShowAim := True;
      FCPUAiming := False;
      FGameState := gsAiming;
    end;
  end;
end;

procedure TFMain.DoExplosion(X, Y, Radius: Single);
var
  CX, CY: Integer;
  DD: Single;
begin
  FExploding := True;
  FExplosionX := X;
  FExplosionY := Y;
  FExplosionRadius := Radius;
  FExplosionFrame := 0;

  // Rimuovi blocchi dal city bitmap e dalla mappa solidi
  for CX := Trunc((X - Radius - 5) / 4) to Trunc((X + Radius + 5) / 4) do
  begin
    for CY := Trunc((Y - Radius - 5) / 4) to Trunc((Y + Radius + 5) / 4) do
    begin
      if (CX >= 0) and (CX < FSolidWidth) and (CY >= 0) and (CY < FSolidHeight) then
      begin
        DD := Sqrt(Sqr(CX * 4 + 2 - X) + Sqr(CY * 4 + 2 - Y));
        if DD <= Radius then
        begin
          FSolid[CX][CY] := False;
          FCityBmp.FillRectS(CX * 4, CY * 4, CX * 4 + 4, CY * 4 + 4, Color32(0, 0, 0, 0));
        end
        else if (DD <= Radius + 5) and FSolid[CX][CY] and (FLookStyle = lsModern) then
        begin
          // Bruciatura sul bordo
          FCityBmp.FillRectS(CX * 4, CY * 4, CX * 4 + 4, CY * 4 + 4, RGB32(45, 35, 32));
        end;
      end;
    end;
  end;
end;

procedure TFMain.ApplyResolution;
var
  I: Integer;
begin
  FScrWidth := Resolutions[FResolutionIndex].W;
  FScrHeight := Resolutions[FResolutionIndex].H;

  // Ridimensiona form e paintbox
  ClientWidth := FScrWidth;
  ClientHeight := FScrHeight;
  pbFondo.SetBounds(0, 0, FScrWidth, FScrHeight);
  pbFondo.Buffer.SetSize(FScrWidth, FScrHeight);

  // Ricrea bitmap
  if Assigned(FSkyBmp) then
    FSkyBmp.Free;
  FSkyBmp := TBitmap32.Create;
  FSkyBmp.SetSize(FScrWidth, FScrHeight);

  if Assigned(FCityBmp) then
    FCityBmp.Free;
  FCityBmp := TBitmap32.Create;
  FCityBmp.SetSize(FScrWidth, FScrHeight);

  // Ridimensiona mappa solidi
  FSolidWidth := FScrWidth div 4;
  FSolidHeight := FScrHeight div 4;
  SetLength(FSolid, FSolidWidth);
  for I := 0 to FSolidWidth - 1 do
    SetLength(FSolid[I], FSolidHeight);

  // Centra finestra
  Position := poScreenCenter;
end;

procedure TFMain.CheckApeDrop;
var
  DA: Integer;
  Supported: Boolean;
  QX: Single;
begin
  for DA := 1 to 2 do
  begin
    if FApe[DA].Alive then
    begin
      // Controlla se c'è supporto sotto i piedi
      repeat
        Supported := False;
        QX := FApe[DA].X - 10;
        while QX <= FApe[DA].X + 10 do
        begin
          if IsSolidAt(QX, FApe[DA].Y + 1) then
          begin
            Supported := True;
            Break;
          end;
          QX := QX + 4;
        end;

        if not Supported then
        begin
          // Cade
          FApe[DA].Y := FApe[DA].Y + 4;

          if FApe[DA].Y > FScrHeight + 60 then
          begin
            FApe[DA].Alive := False;
            if FHitApe = 0 then
              FHitApe := DA;
            Break;
          end;
        end;
      until Supported or not FApe[DA].Alive;
    end;
  end;
end;

procedure TFMain.tmrGameTimer(Sender: TObject);
begin
  case FGameState of
    gsMenu:
      begin
        // Menu statico, aggiornato da input
      end;

    gsPlaying:
      begin
        // Countdown inizio round
        Dec(FAnimTimer);
        if FAnimTimer <= 0 then
        begin
          FShowAim := True;
          FCPUAiming := False;
          FGameState := gsAiming;
        end;
      end;

    gsAiming:
      begin
        if FApe[FCurrentPlayer].IsCPU then
          UpdateCPUAim
        else
          UpdateAiming;
      end;

    gsThrowing:
      UpdateThrowing;

    gsVictory:
      begin
        Inc(FAnimFrame);

        // Animazione chest-beating
        if FAnimFrame < 36 then
        begin
          if (FAnimFrame div 4) mod 2 = 0 then
            FApe[FWinner].Pose := apChest1
          else
            FApe[FWinner].Pose := apChest2;
        end
        else
          FApe[FWinner].Pose := apArmsUp;

        if FAnimFrame >= 50 then
        begin
          FApe[FWinner].Pose := apStanding;

          if FApe[FWinner].Score >= FTargetScore then
          begin
            FAnimFrame := 0;
            FGameState := gsGameOver;
          end
          else
            NewRound;
        end;
      end;

    gsGameOver:
      begin
        Inc(FAnimFrame);
        if (FAnimFrame div 12) mod 2 = 0 then
          FApe[FWinner].Pose := apArmsUp
        else
          FApe[FWinner].Pose := apStanding;
      end;
  end;

  // Aggiorna esplosione
  if FExploding then
  begin
    Inc(FExplosionFrame);
    if FExplosionFrame > 12 then
      FExploding := False;
  end;

  pbFondo.Invalidate;
end;

procedure TFMain.pbFondoPaintBuffer(Sender: TObject);
var
  XRR: Single;
begin
  DrawScene;

  // Disegna esplosione se attiva
  if FExploding then
  begin
    XRR := FExplosionRadius * (0.3 + 0.7 * FExplosionFrame / 12);

    if FLookStyle = lsClassic then
    begin
      FillCircle(pbFondo.Buffer, FExplosionX, FExplosionY, XRR, RGB32(170, 0, 0));
      FillCircle(pbFondo.Buffer, FExplosionX, FExplosionY, XRR * 0.6, RGB32(255, 85, 85));
    end
    else
    begin
      FillCircle(pbFondo.Buffer, FExplosionX, FExplosionY, XRR, RGB32(230, 70 + FExplosionFrame * 6, 20));
      FillCircle(pbFondo.Buffer, FExplosionX, FExplosionY, XRR * 0.65, RGB32(255, 190, 70));
      FillCircle(pbFondo.Buffer, FExplosionX, FExplosionY, XRR * 0.3, RGB32(255, 250, 220));
    end;
  end;

  // Banana in volo
  if (FGameState = gsThrowing) and (FThrowResult = 0) then
  begin
    if FBananaY < 0 then
    begin
      // Freccia indicatore fuori schermo
      pbFondo.Buffer.LineS(Round(FBananaX), 22, Round(FBananaX) - 5, 30, RGB32(255, 220, 60));
      pbFondo.Buffer.LineS(Round(FBananaX), 22, Round(FBananaX) + 5, 30, RGB32(255, 220, 60));
      pbFondo.Buffer.LineS(Round(FBananaX) - 5, 30, Round(FBananaX) + 5, 30, RGB32(255, 220, 60));
    end
    else
      DrawBanana(FBananaX, FBananaY, FBananaSpin);
  end;

  DrawHUD;

  if FShowAim and (FGameState = gsAiming) then
    DrawAim;

  // Overlay stato
  case FGameState of
    gsMenu:
      DrawMenu;

    gsHowTo:
      DrawHowTo;

    gsPlaying:
      DrawRoundStart;

    gsVictory:
      DrawVictory;

    gsGameOver:
      DrawGameOver;

    gsAskQuit:
      begin
        DrawAim;
        DrawAskQuit;
      end;

    gsAiming:
      if FApe[FCurrentPlayer].IsCPU then
      begin
        // Mostra "thinking"
        pbFondo.Buffer.RenderText(240, 44, FApe[FCurrentPlayer].Name + ' IS THINKING...', RGB32(255, 255, 255));
      end;
  end;
end;

procedure TFMain.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  TargetValues: array[1..3] of Integer;
begin
  TargetValues[1] := 3;
  TargetValues[2] := 5;
  TargetValues[3] := 10;

  Include(FKeysDown, Key);

  if FLastKeyCode <> Key then
  begin
    FKeyRepeatCount := 0;
    FLastKeyCode := Key;
  end;

  case FGameState of
    gsMenu:
      case Key of
        VK_UP:
          begin
            Dec(FMenuSelection);
            if FMenuSelection < 1 then FMenuSelection := 9;
          end;

        VK_DOWN:
          begin
            Inc(FMenuSelection);
            if FMenuSelection > 9 then FMenuSelection := 1;
          end;

        VK_LEFT, VK_RIGHT:
          case FMenuSelection of
            2: FNumPlayers := 3 - FNumPlayers;
            3: begin
                 if Key = VK_LEFT then
                   FSkillLevel := ((FSkillLevel - 2 + 3) mod 3) + 1
                 else
                   FSkillLevel := (FSkillLevel mod 3) + 1;
               end;
            4: begin
                 if Key = VK_LEFT then
                   FTargetScore := TargetValues[((FTargetScore div 3) - 1 + 3) mod 3 + 1]
                 else
                 begin
                   case FTargetScore of
                     3: FTargetScore := 5;
                     5: FTargetScore := 10;
                     10: FTargetScore := 3;
                   end;
                 end;
               end;
            5: begin
                 if Key = VK_LEFT then
                   FGravityIndex := ((FGravityIndex - 2 + 4) mod 4) + 1
                 else
                   FGravityIndex := (FGravityIndex mod 4) + 1;
               end;
            6: begin
                 if FLookStyle = lsModern then
                   FLookStyle := lsClassic
                 else
                   FLookStyle := lsModern;
                 PreRenderApes;
                 NewCity;
               end;
            7: begin
                 // Risoluzione
                 if Key = VK_LEFT then
                   FResolutionIndex := (FResolutionIndex - 1 + RESOLUTION_COUNT) mod RESOLUTION_COUNT
                 else
                   FResolutionIndex := (FResolutionIndex + 1) mod RESOLUTION_COUNT;
                 ApplyResolution;
                 NewCity;
               end;
          end;

        VK_RETURN, VK_SPACE:
          case FMenuSelection of
            1: NewGame;
            8: FGameState := gsHowTo;
            9: Close;
          end;

        VK_ESCAPE:
          Close;
      end;

    gsHowTo:
      FGameState := gsMenu;

    gsAiming:
      if not FApe[FCurrentPlayer].IsCPU then
      begin
        case Key of
          VK_RETURN, VK_SPACE:
            begin
              FShowAim := False;
              StartThrow;
            end;

          VK_ESCAPE:
            begin
              FPrevState := FGameState;
              FGameState := gsAskQuit;
            end;
        end;
      end;

    gsAskQuit:
      case Key of
        Ord('Y'):
          begin
            FGameState := gsMenu;
            InitGame;
          end;
        Ord('N'), VK_ESCAPE:
          FGameState := FPrevState;
      end;

    gsGameOver:
      if Key in [VK_RETURN, VK_SPACE, VK_ESCAPE] then
      begin
        FApe[FWinner].Pose := apStanding;
        FGameState := gsMenu;
        InitGame;
      end;
  end;
end;

procedure TFMain.FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  Exclude(FKeysDown, Key);

  if not (VK_UP in FKeysDown) and not (VK_DOWN in FKeysDown) and
     not (VK_LEFT in FKeysDown) and not (VK_RIGHT in FKeysDown) then
    FKeyRepeatCount := 0;
end;

end.
