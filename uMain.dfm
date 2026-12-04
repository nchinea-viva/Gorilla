object FMain: TFMain
  Left = 0
  Top = 0
  BorderStyle = bsSingle
  Caption = 'Roof Kings'
  ClientHeight = 773
  ClientWidth = 1030
  Color = clBlack
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Tahoma'
  Font.Style = []
  KeyPreview = True
  OldCreateOrder = False
  Position = poScreenCenter
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  OnKeyDown = FormKeyDown
  OnKeyUp = FormKeyUp
  PixelsPerInch = 96
  TextHeight = 13
  object pbFondo: TPaintBox32
    Left = 0
    Top = 0
    Width = 1024
    Height = 768
    TabOrder = 0
    OnPaintBuffer = pbFondoPaintBuffer
  end
  object tmrGame: TTimer
    Enabled = False
    Interval = 33
    OnTimer = tmrGameTimer
    Left = 296
    Top = 232
  end
end
