unit uTelegramTypes;

interface

uses
  Generics.Collections, JSON;

type
  TTelegramUser = class
  private
    FId: string;
    FIsBot: Boolean;
    FFirstName: string;
    FLastName: string;
    FUsername: String;
  public
    property Id: string read FId;
    property IsBot: Boolean read FIsBot;
    property FirstName: string read FFirstName;
    property LastName: string read FLastName;
    property Username: string read FUsername;

    constructor Create(const AUser: TJSONObject);
  end;

  TTelegramKeyboardButton = class abstract
  protected
    FJSON: TJSONObject;
  public
    constructor Create; overload;
    constructor Create(const AText: string); overload;
    destructor Destroy; override;

    function ToString: string; override;

    property JSON: TJSONObject read FJSON;
  end;

  TTelegramButtonStyle = (tbsNone, tbsPrimary, tbsDanger, tbsSuccess);

  TTelegramInlineKeyboardButton = class(TTelegramKeyboardButton)
  public
    constructor Create(const AText, ACallBackData: string); overload;

    function SetText(const AText: string): TTelegramInlineKeyboardButton;
    function SetCallback(const ACallbackData: string): TTelegramInlineKeyboardButton;
    function SetUrl(const AUrl: string): TTelegramInlineKeyboardButton;
    function SetStyle(const AStyle: TTelegramButtonStyle): TTelegramInlineKeyboardButton;
    function Clone: TTelegramInlineKeyboardButton;
  end;

  TTelegramReplyKeyboardButton = class(TTelegramKeyboardButton)
  public
    function SetText(const AText: string): TTelegramReplyKeyboardButton;
    function RequestContact: TTelegramReplyKeyboardButton;
    function Clone: TTelegramReplyKeyboardButton;
  end;

  TTelegramInlineKeyboardButtonsArray = array of TTelegramInlineKeyboardButton;
  TTelegramReplyKeyboardButtonsArray = array of TTelegramReplyKeyboardButton;

  TTelegramKeyboardMarkup = class abstract
  protected
    FKeyboard: TJSONArray;
    FButtons: TObjectList<TTelegramKeyboardButton>;
    function InternalAddRow: TJSONArray;
    function InternalAddButton(const AButton: TTelegramKeyboardButton; const ARow: Integer): Integer;
  public
    constructor Create;
    destructor Destroy; override;

    function RowCount: Integer;
    function ToString: string; override; abstract;
  end;

  TTelegramReplyKeyboardRemove = class(TTelegramKeyboardMarkup)
  public
    function ToString: string; override;
  end;

  TTelegramInlineKeyboardMarkup = class(TTelegramKeyboardMarkup)
  public
    constructor Create(const ARows
      : Array of TTelegramInlineKeyboardButtonsArray); overload;

    procedure AddRow(const AButtons: TTelegramInlineKeyboardButtonsArray);
    function AddButton(const AButton: TTelegramInlineKeyboardButton;
      const ARow: integer = -1): Integer; overload;
    function AddButton(const AText, AData: string; const ARow: Integer = -1;
      const AStyle: TTelegramButtonStyle = tbsNone): Integer; overload;
    function AddUrlButton(const AText, AUrl: string; const ARow: Integer = -1): Integer;

    function ToString: string; override;
  end;

  TTelegramReplyKeyboardMarkup = class(TTelegramKeyboardMarkup)
  private
    FPersistent: Boolean;
  public
    constructor Create(const ARows: Array of TTelegramReplyKeyboardButtonsArray); overload;

    procedure AddRow(const AButtons: TTelegramReplyKeyboardButtonsArray);
    procedure AddButton(const AButton: TTelegramReplyKeyboardButton; const ARow: integer = -1); overload;
    procedure AddButton(const AText: string; const ARow: integer = -1); overload;

    property Persistent: Boolean read FPersistent write FPersistent;

    function ToString: string; override;
  end;

  TTelegramContact = class
  public
    Name: string;
    Phone: string;
    UserId: string;

    constructor Create(const AContact: TJSONObject);
    destructor Destroy; override;
  end;

  TTelegramChat = class
  public
    Id: string;
    ChatType: string;
    Name: string;

    constructor Create(const AChat: TJSONObject);
  end;

  TTelegramMessageEntity = record
    Kind: string;
    Offset: Integer;
    Length: Integer;
    Url: string;
    Language: string;
  end;

  TTelegramMessageEntities = TArray<TTelegramMessageEntity>;

  TTelegramMessage = class
  private
    FMessageId: integer;
    FFrom: TTelegramUser;
    FText: String;
    FEntities: TTelegramMessageEntities;
    FChat: string;
    FPhotoId: string;
    FDocumentId: string;
    FContact: TTelegramContact;
    FReplyTo: TTelegramMessage;
    FForwardFrom: TTelegramUser;
    FTime: Int64;
  public
    constructor Create(const AMessage: TJSONObject); overload;
    constructor Create(const AChat: string; const AMessageId: Integer); overload;
    destructor Destroy; override;

    property MessageId: integer read FMessageId write FMessageId;
    property From: TTelegramUser read FFrom;
    property Text: string read FText write FText;
    property Entities: TTelegramMessageEntities read FEntities;
    property Chat: string read FChat write FChat;
    property Contact: TTelegramContact read FContact;
    property Photo: string read FPhotoId;
    property Document: string read FDocumentId;
    property ReplyTo: TTelegramMessage read FReplyTo;
    property ForwardFrom: TTelegramUser read FForwardFrom;
    property Time: Int64 read FTime;
  end;

  TTelegramCallbackQuery = class
  private
    FId: string;
    FFrom: TTelegramUser;
    FAtMessage: TTelegramMessage;
    FData: string;
  public
    constructor Create(const ACallbackQuery: TJSONObject);
    destructor Destroy; override;

    property Id: string read FId;
    property From: TTelegramUser read FFrom;
    property AtMessage: TTelegramMessage read FAtMessage;
    property Data: string read FData;
  end;

  TTelegramMediaType = (tmtPhoto);

  TOnTelegramMessage = reference to function(const AMessage
    : TTelegramMessage): Boolean;
  TOnTelegramCallbackQuery = reference to function(const ACallbackQuery
    : TTelegramCallbackQuery): Boolean;

function ActionId(const AAction: string; const AActions: array of string): Integer;

function ParseTelegramMessageEntities(const AJSON, AText: string): TTelegramMessageEntities;
function SerializeTelegramMessageEntities(const AEntities: TTelegramMessageEntities): string;
function TelegramMessageEntitiesToJSON(const AEntities: TTelegramMessageEntities): TJSONArray;
function ShiftTelegramMessageEntities(const AEntities: TTelegramMessageEntities;
  const AOffset: Integer): TTelegramMessageEntities;

implementation

uses
  SysUtils, Character, RegularExpressions, uJSONHelper;

function IsTextBoundary(const AText: string; const AOffset: Integer): Boolean;
begin
  Result := (AOffset = 0) or (AOffset = Length(AText)) or
    not (AText[AOffset].IsHighSurrogate and AText[AOffset + 1].IsLowSurrogate);
end;

function IsTelegramDecoration(const AKind: string): Boolean;
begin
  Result := (AKind = 'bold') or (AKind = 'italic') or (AKind = 'underline') or
    (AKind = 'strikethrough') or (AKind = 'spoiler');
end;

function CanCombineTelegramEntities(const AFirst, ASecond: TTelegramMessageEntity): Boolean;
var
  vFirstEnd, vSecondEnd: Integer;
begin
  vFirstEnd := AFirst.Offset + AFirst.Length;
  vSecondEnd := ASecond.Offset + ASecond.Length;
  if (vFirstEnd <= ASecond.Offset) or (vSecondEnd <= AFirst.Offset) then
    Exit(True);
  if (AFirst.Kind = ASecond.Kind) and (AFirst.Offset = ASecond.Offset) and (vFirstEnd = vSecondEnd) then
    Exit(False);
  if (AFirst.Kind = 'code') or (AFirst.Kind = 'pre') or (ASecond.Kind = 'code') or (ASecond.Kind = 'pre') then
    Exit(False);
  Result := (IsTelegramDecoration(AFirst.Kind) or IsTelegramDecoration(ASecond.Kind)) and
    (((AFirst.Offset <= ASecond.Offset) and (vFirstEnd >= vSecondEnd)) or
    ((ASecond.Offset <= AFirst.Offset) and (vSecondEnd >= vFirstEnd)));
end;

function ReadTelegramMessageEntities(const AItems: TJSONValue; const AText: string): TTelegramMessageEntities;
var
  vItem: TJSONObject;
  vEntity: TTelegramMessageEntity;
  vValue, vOffset, vLength: TJSONValue;
  vCount, I: Integer;
begin
  Result := nil;
  if not (AItems is TJSONArray) or (AText = '') then
    Exit;

  SetLength(Result, TJSONArray(AItems).Count);
  vCount := 0;
  for vValue in TJSONArray(AItems) do
  begin
    if not (vValue is TJSONObject) then
      Continue;
    vItem := TJSONObject(vValue);
    vEntity.Kind := vItem.ExtractString('type');
    if not IsTelegramDecoration(vEntity.Kind) and (vEntity.Kind <> 'code') and
      (vEntity.Kind <> 'pre') and (vEntity.Kind <> 'text_link') then
      Continue;
    vOffset := vItem.GetValue('offset');
    vLength := vItem.GetValue('length');
    if not (vOffset is TJSONNumber) or not (vLength is TJSONNumber) then
      Continue;
    if not TryStrToInt(vOffset.Value, vEntity.Offset) or not TryStrToInt(vLength.Value, vEntity.Length) then
      Continue;
    if (vEntity.Offset < 0) or (vEntity.Offset >= Length(AText)) or (vEntity.Length <= 0) or
      (vEntity.Length > Length(AText) - vEntity.Offset) then
      Continue;
    if not IsTextBoundary(AText, vEntity.Offset) or
      not IsTextBoundary(AText, vEntity.Offset + vEntity.Length) then
      Continue;

    vEntity.Url := '';
    vEntity.Language := '';
    if vEntity.Kind = 'text_link' then
    begin
      vEntity.Url := vItem.ExtractString('url');
      if not TRegEx.IsMatch(vEntity.Url, '\Ahttps?://[^/\s?#]+[^\s]*\z', [roIgnoreCase]) then
        Continue;
    end
    else if vEntity.Kind = 'pre' then
      vEntity.Language := vItem.ExtractString('language');

    I := 0;
    while (I < vCount) and CanCombineTelegramEntities(Result[I], vEntity) do
      Inc(I);
    if I <> vCount then
      Continue;
    Result[vCount] := vEntity;
    Inc(vCount);
  end;
  SetLength(Result, vCount);
end;

function ParseTelegramMessageEntities(const AJSON, AText: string): TTelegramMessageEntities;
var
  vJSON: TJSONValue;
begin
  Result := nil;
  if (AJSON = '') or (AText = '') then
    Exit;

  vJSON := TJSONObject.ParseJSONValue(AJSON);
  try
    if vJSON is TJSONArray then
      Result := ReadTelegramMessageEntities(TJSONArray(vJSON), AText);
  finally
    vJSON.Free;
  end;
end;

function TelegramMessageEntitiesToJSON(const AEntities: TTelegramMessageEntities): TJSONArray;
var
  vItem: TJSONObject;
  vEntity: TTelegramMessageEntity;
begin
  Result := TJSONArray.Create;
  for vEntity in AEntities do
  begin
    vItem := TJSONObject.Create;
    Result.AddElement(vItem);
    vItem.AddPair('type', vEntity.Kind);
    vItem.StoreInteger('offset', vEntity.Offset);
    vItem.StoreInteger('length', vEntity.Length);
    if vEntity.Url <> '' then
      vItem.AddPair('url', vEntity.Url);
    if vEntity.Language <> '' then
      vItem.AddPair('language', vEntity.Language);
  end;
end;

function SerializeTelegramMessageEntities(const AEntities: TTelegramMessageEntities): string;
var
  vJSON: TJSONArray;
begin
  if Length(AEntities) = 0 then
    Exit('');

  vJSON := TelegramMessageEntitiesToJSON(AEntities);
  try
    Result := vJSON.ToJSON;
  finally
    vJSON.Free;
  end;
end;

function ShiftTelegramMessageEntities(const AEntities: TTelegramMessageEntities;
  const AOffset: Integer): TTelegramMessageEntities;
var
  I: Integer;
begin
  Result := Copy(AEntities);
  for I := 0 to High(Result) do
    Inc(Result[I].Offset, AOffset);
end;

function ActionId(const AAction: string; const AActions: array of string): Integer;
var
  i: integer;
begin
  Result := -1;
  for i := 0 to Length(AActions) - 1 do
    if AActions[i] = AAction then
    begin
      Result := i;
      Break;
    end;
end;

{ TTelegramMessage }

constructor TTelegramMessage.Create(const AMessage: TJSONObject);
var
  vUser, vChat, vContact, vDocument: TJSONObject;
  vPhoto: TJSONArray;
  vReplyTo, vForwardFrom: TJSONObject;
begin
  FMessageId := AMessage.ExtractInteger('message_id');
  FTime := AMessage.ExtractInt64('date');
  FText := AMessage.ExtractString('text');
  FEntities := ReadTelegramMessageEntities(AMessage.GetValue('entities'), FText);
  FContact := nil;
  FReplyTo := nil;
  FFrom := nil;
  FChat := '';

  vUser := AMessage.ExtractObject('from');
  if Assigned(vUser) then
    FFrom := TTelegramUser.Create(vUser);

  vChat := AMessage.ExtractObject('chat');
  if Assigned(vChat) then
    FChat := vChat.ExtractString('id');

  vContact := AMessage.ExtractObject('contact');
  if Assigned(vContact) then
    FContact := TTelegramContact.Create(vContact);

  vPhoto := AMessage.ExtractArray('photo');
  if Assigned(vPhoto) then
  begin
    FPhotoId := TJSONObject(vPhoto.Items[0]).ExtractString('file_id');
    FText := AMessage.ExtractString('caption');
    FEntities := ReadTelegramMessageEntities(AMessage.GetValue('caption_entities'), FText);
  end;

  vDocument := AMessage.ExtractObject('document');
  if Assigned(vDocument) then
    FDocumentId := vDocument.ExtractString('file_id');

  vReplyTo := AMessage.ExtractObject('reply_to_message');
  if Assigned(vReplyTo) then
    FReplyTo := TTelegramMessage.Create(vReplyTo);

  vForwardFrom := AMessage.ExtractObject('forward_from');
  if Assigned(vForwardFrom) then
    FForwardFrom := TTelegramUser.Create(vForwardFrom);
end;

constructor TTelegramMessage.Create(const AChat: string; const AMessageId: Integer);
begin
  FMessageId := AMessageId;
  FChat := AChat;
  FText := '';
  FPhotoId := '';
  FDocumentId := '';
  FContact := nil;
  FReplyTo := nil;
  FFrom := nil;
  FForwardFrom := nil;
  FTime := 0;
end;

destructor TTelegramMessage.Destroy;
begin
  FText := '';
  FChat := '';
  FreeAndNil(FFrom);
  FreeAndNil(FForwardFrom);
  FreeAndNil(FContact);
  FreeAndNil(FReplyTo);
  inherited;
end;

{ TTelegramUser }

constructor TTelegramUser.Create(const AUser: TJSONObject);
begin
  FId := AUser.ExtractString('id');
  FIsBot := AUser.ExtractBoolean('is_bot');
  FFirstName := AUser.ExtractString('first_name');
  FLastName := AUser.ExtractString('last_name');
  FUsername := AUser.ExtractString('username');
end;

{ TTelegramCallbackQuery }

constructor TTelegramCallbackQuery.Create(const ACallbackQuery: TJSONObject);
begin
  FId := ACallbackQuery.ExtractString('id');
  FFrom := TTelegramUser.Create(ACallbackQuery.ExtractObject('from'));
  FAtMessage := TTelegramMessage.Create(ACallbackQuery.ExtractObject('message'));
  FData := ACallbackQuery.ExtractString('data');
end;

destructor TTelegramCallbackQuery.Destroy;
begin
  FId := '';
  FreeAndNil(FFrom);
  FreeAndNil(FAtMessage);
  FData := '';
end;

{ TTelegramInlineKeyboardButton }

function TTelegramInlineKeyboardButton.Clone: TTelegramInlineKeyboardButton;
begin
  Result := TTelegramInlineKeyboardButton.Create;
  FreeAndNil(Result.FJSON);
  Result.FJSON := TJSONObject(FJSON.Clone);
end;

constructor TTelegramInlineKeyboardButton.Create(const AText,
  ACallBackData: string);
begin
  inherited Create;
  FJSON.StoreString('text', AText);
  FJSON.StoreString('callback_data', ACallbackData);
end;

function TTelegramInlineKeyboardButton.SetCallback(
  const ACallbackData: string): TTelegramInlineKeyboardButton;
begin
  FJSON.StoreString('callback_data', ACallbackData);
  Result := Self;
end;

function TTelegramInlineKeyboardButton.SetUrl(const AUrl: string): TTelegramInlineKeyboardButton;
begin
  if AUrl <> '' then
    FJSON.StoreString('url', AUrl);
  Result := Self;
end;

function TTelegramInlineKeyboardButton.SetStyle(const AStyle: TTelegramButtonStyle): TTelegramInlineKeyboardButton;
begin
  case AStyle of
    tbsPrimary: FJSON.StoreString('style', 'primary');
    tbsDanger: FJSON.StoreString('style', 'danger');
    tbsSuccess: FJSON.StoreString('style', 'success');
  end;
  Result := Self;
end;

function TTelegramInlineKeyboardButton.SetText(const AText: string): TTelegramInlineKeyboardButton;
begin
  FJSON.StoreString('text', AText);
  Result := Self;
end;

{ TTelegramReplyKeyboardButton }

function TTelegramReplyKeyboardButton.Clone: TTelegramReplyKeyboardButton;
begin
  Result := TTelegramReplyKeyboardButton.Create;
  FreeAndNil(Result.FJSON);
  Result.FJSON := TJSONObject(FJSON.Clone);
end;

function TTelegramReplyKeyboardButton.RequestContact: TTelegramReplyKeyboardButton;
begin
  FJSON.StoreBoolean('request_contact', True);
  Result := Self;
end;

function TTelegramReplyKeyboardButton.SetText(const AText: string): TTelegramReplyKeyboardButton;
begin
  FJSON.StoreString('text', AText);
  Result := Self;
end;

{ TTelegramKeyboardMarkup }

constructor TTelegramKeyboardMarkup.Create;
begin
  FKeyboard := TJSONArray.Create;
  FButtons := TObjectList<TTelegramKeyboardButton>.Create(True);
end;

destructor TTelegramKeyboardMarkup.Destroy;
begin
  FreeAndNil(FKeyboard);
  FreeAndNil(FButtons);
  inherited;
end;

function TTelegramKeyboardMarkup.InternalAddButton(const AButton: TTelegramKeyboardButton;
  const ARow: Integer): Integer;
var
  vRow: TJSONArray;
  vJSONButton: TJSONObject;
begin
  if (ARow < 0) or (ARow >= FKeyboard.Count) then
  begin
    vRow := InternalAddRow;
    Result := FKeyboard.Count - 1;
  end
  else
  begin
    vRow := TJSONArray(FKeyboard.Items[ARow]);
    Result := ARow;
  end;
  vJSONButton := TJSONObject(AButton.JSON.Clone);
  vRow.Add(vJSONButton);
  FButtons.Add(AButton);
end;

function TTelegramKeyboardMarkup.RowCount: Integer;
begin
  Result := FKeyboard.Count;
end;

function TTelegramKeyboardMarkup.InternalAddRow: TJSONArray;
begin
  Result := TJSONArray.Create;
  FKeyboard.Add(Result);
end;

{ TTelegramInlineKeyboardMarkup }

function TTelegramInlineKeyboardMarkup.AddButton(const AButton
  : TTelegramInlineKeyboardButton; const ARow: integer): Integer;
begin
  Result := InternalAddButton(AButton, ARow);
end;

function TTelegramInlineKeyboardMarkup.AddButton(const AText, AData: string;
  const ARow: Integer = -1; const AStyle: TTelegramButtonStyle = tbsNone): Integer;
var
  vButton: TTelegramInlineKeyboardButton;
begin
  vButton := TTelegramInlineKeyboardButton.Create(AText, AData);
  vButton.SetStyle(AStyle);
  Result := InternalAddButton(vButton, ARow);
end;

procedure TTelegramInlineKeyboardMarkup.AddRow(const AButtons
  : TTelegramInlineKeyboardButtonsArray);
var
  vButton: TTelegramInlineKeyboardButton;
  vJSONButton: TJSONObject;
  vRow: TJSONArray;
begin
  vRow := InternalAddRow;
  for vButton in AButtons do
  begin
    vJSONButton := TJSONObject(vButton.JSON.Clone);
    vRow.Add(vJSONButton);
    FButtons.Add(vButton);
  end;
end;

function TTelegramInlineKeyboardMarkup.AddUrlButton(const AText, AUrl: string;
  const ARow: Integer): Integer;
var
  vButton: TTelegramInlineKeyboardButton;
begin
  vButton := TTelegramInlineKeyboardButton.Create(AText, '-1');
  vButton.SetUrl(AUrl);
  Result := InternalAddButton(vButton, ARow);
end;

constructor TTelegramInlineKeyboardMarkup.Create(const ARows
  : array of TTelegramInlineKeyboardButtonsArray);
var
  vRow: TTelegramInlineKeyboardButtonsArray;
begin
  inherited Create;
  for vRow in ARows do
    AddRow(vRow);
end;

function TTelegramInlineKeyboardMarkup.ToString: string;
var
  jObj: TJSONObject;
  vKeyboard: TJSONArray;
begin
  jObj := TJSONObject.Create;
  try
    vKeyboard := TJSONArray(FKeyboard.Clone);
    jObj.AddPair('inline_keyboard', TJSONArray(vKeyboard));
    Result := jObj.ToString;
  finally
    FreeAndNil(jObj);
  end;
end;

{ TTelegramReplyKeyboardMarkup }

procedure TTelegramReplyKeyboardMarkup.AddButton(const AButton: TTelegramReplyKeyboardButton; const ARow: integer);
begin
  InternalAddButton(AButton, ARow);
end;

procedure TTelegramReplyKeyboardMarkup.AddButton(const AText: string;
  const ARow: integer);
var
  vButton: TTelegramReplyKeyboardButton;
begin
  vButton := TTelegramReplyKeyboardButton.Create(AText);
  InternalAddButton(vButton, ARow);
end;

procedure TTelegramReplyKeyboardMarkup.AddRow(const AButtons: TTelegramReplyKeyboardButtonsArray);
var
  vButton: TTelegramReplyKeyboardButton;
  vJSONButton: TJSONObject;
  vRow: TJSONArray;
begin
  vRow := InternalAddRow;
  for vButton in AButtons do
  begin
    vJSONButton := TJSONObject(vButton.JSON.Clone);
    FButtons.Add(vButton);
    vRow.Add(vJSONButton);
  end;
end;

constructor TTelegramReplyKeyboardMarkup.Create(
  const ARows: array of TTelegramReplyKeyboardButtonsArray);
var
  vRow: TTelegramReplyKeyboardButtonsArray;
begin
  inherited Create;
  FPersistent := True;
  for vRow in ARows do
    AddRow(vRow);
end;

function TTelegramReplyKeyboardMarkup.ToString: string;
var
  jObj: TJSONObject;
  vKeyboard: TJSONArray;
begin
  jObj := TJSONObject.Create;
  try
    vKeyboard := TJSONArray(FKeyboard.Clone);
    jObj.AddPair('keyboard', TJSONArray(vKeyboard));
    jObj.StoreBoolean('is_persistent', FPersistent);
    jObj.StoreBoolean('resize_keyboard', True);
    Result := jObj.ToJSON;
  finally
    FreeAndNil(jObj);
  end;
end;

{ TTelegramContact }

constructor TTelegramContact.Create(const AContact: TJSONObject);
begin
  Phone := AContact.ExtractString('phone_number');
  UserId := AContact.ExtractString('user_id');
  Name := AContact.ExtractString('first_name');
end;

destructor TTelegramContact.Destroy;
begin
  Phone := '';
  inherited;
end;

{ TTelegramKeyboardButton }

constructor TTelegramKeyboardButton.Create(const AText: string);
begin
  Create;
  FJSON.StoreString('text', AText);
end;

constructor TTelegramKeyboardButton.Create;
begin
  FJSON := TJSONObject.Create;
end;

destructor TTelegramKeyboardButton.Destroy;
begin
  FreeAndNil(FJSON);
  inherited;
end;

function TTelegramKeyboardButton.ToString: string;
begin
  Result := FJSON.ToJSON;
end;

{ TTelegramReplyKeyboardRemove }

function TTelegramReplyKeyboardRemove.ToString: string;
begin
  Result := '{"remove_keyboard": true}';
end;

{ TTelegramChat }

constructor TTelegramChat.Create(const AChat: TJSONObject);
begin
  Id := AChat.ExtractString('id');
  ChatType := AChat.ExtractString('type');
  Name := AChat.ExtractString('first_name') + ' ' + AChat.ExtractString('last_name');
end;

end.
