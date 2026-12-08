unit uTelegramBot;

interface

uses
  System.Classes, System.SysUtils, System.Generics.Collections,
  uTelegramTypes, uRichMessage, Net.URLClient, Net.HttpClient, JSON, Types, uTelegramSendQueue;

type
  TTelegramBot = class;
  TTelegramUpdateType = (tutNone, tutMessage, tutCallbackQuery);

  // TIntArray = array of Integer;
  // TIntDoubleArray = array of TIntArray;

  TTelegramBot = class
  private
    FBotToken: string;
    FLastUpdate: UInt64;

    FHTTPClient: THTTPClient;
    FPollingHTTPClient: THTTPClient;
    FBotUrl: string;
    FLog: TFileStream;

    FBeforeSend: TFunc<string, Boolean>;
    procedure ProceedMessage(const AUpdate: TJSONObject);
    procedure ProceedCallbackQuery(const AUpdate: TJSONObject);

    function GetUpdate: TJSONObject;
    function GetUpdateType(const AUpdate: TJSONObject): TTelegramUpdateType;
    function PostMethod(const AMethodName: String; const AParams: TStringList;
      const AReplyMarkup: TTelegramKeyboardMarkup = nil; AHTTPClient: THTTPClient = nil): string;
    procedure PostMethodAsync(const AMethodName: String; const AParams: TStringList; const AKind: TTelegramQueueKind;
      const AReplyMarkup: TTelegramKeyboardMarkup = nil; const AOnSent: TProc<string> = nil);

    procedure SetBotToken(const Value: string);
    function IsSendAllowed(const AChatId: string): Boolean;
  protected
    FStartTime: Int64; // unix
    function GetMe: string;
    function RequestUpdates(const AParams: TStringList): string; virtual;
    procedure DoOnPollResult(ASucceeded: Boolean); virtual;
    procedure DoBeforeDispatchUpdate; virtual;
    function DoOnMessage(const AMessage: TTelegramMessage): Boolean; virtual;
    function DoOnCallbackQuery(const ACallbackQuery: TTelegramCallbackQuery): Boolean; virtual;
  public
    constructor Create(const AToken: string); virtual;
    destructor Destroy; override;

    procedure Poll; virtual;
    procedure ProcessUpdate(const AUpdate: TJSONObject);
    procedure StartPolling; virtual;
    procedure SetWebhook(const AUrl: string; const ASecretToken: string = ''; const ACertPath: string = '');
    procedure DeleteWebhook;

    procedure AnswerCallbackQuery(const ACallbackId: String; const AMessage: string = '');
    procedure SetMyCommands(const ACommands: TStringList);
    procedure SetMyDescription(const ADescription: string; const ALanguageCode: string = '');
    procedure SetMyShortDescription(const AShortDescription: string; const ALanguageCode: string = '');

    function GetChat(const AChat: string): TTelegramChat;
    function SendPhoto(const AChatId, APhotoId: string; const AText: string = '';
      const AReplyMarkup: TTelegramKeyboardMarkup = nil; const ASpoiler: Boolean = False;
      const AOnSent: TProc<string> = nil; const AKind: TTelegramQueueKind = tqkSend;
      const AEntities: TTelegramMessageEntities = nil): string; overload;
    // Отправить фото напрямую из потока (без временного файла на диске). Забирает владение AStream.
    function SendPhoto(const AChatId: string; const AStream: TStream; const AFileName: string;
      const AText: string = ''; const AReplyMarkup: TTelegramKeyboardMarkup = nil;
      const ASpoiler: Boolean = False; const AOnSent: TProc<string> = nil;
      const AKind: TTelegramQueueKind = tqkSend;
      const AEntities: TTelegramMessageEntities = nil): string; overload;
    procedure SendDocument(const AChatId, ADocumentId: string; const AText: string = '';
      const AReplyMarkup: TTelegramKeyboardMarkup = nil; const AEntities: TTelegramMessageEntities = nil);
    procedure SendFile(const AChatId, AFilename: string; const AText: string = '';
      const AOnSent: TProc<string> = nil);
    procedure GetFile(const AFileId: string; const AOnSent: TProc<string>);

    procedure SendMediaGroup(const AChatId: string; const AMedia: TList<string>; const AType: TTelegramMediaType;
      const AText: string = ''; const AOnSent: TProc<string> = nil);
    procedure SendRichMessage(const AChatId: string; const ARichMessage: TRichMessage;
      const AReplyMarkup: TTelegramKeyboardMarkup = nil; const AOnSent: TProc<string> = nil);

    procedure CopyMessage(const ATargetChat: string; const AMessage: TTelegramMessage); overload;

    function SendMessage(const AChatId, AText: string; const AReplyMarkup: TTelegramKeyboardMarkup = nil;
      const AOnSent: TProc<string> = nil; const AKind: TTelegramQueueKind = tqkSend;
      const AEntities: TTelegramMessageEntities = nil): string;
    function EditMessageText(const AMessage: TTelegramMessage; const AText: string;
      const AReplyMarkup: TTelegramInlineKeyboardMarkup = nil; const AOnSent: TProc<string> = nil;
      const AEntities: TTelegramMessageEntities = nil): string;
    function EditMessageCaption(const AMessage: TTelegramMessage; const ACaption: string;
      const AReplyMarkup: TTelegramInlineKeyboardMarkup = nil;
      const AEntities: TTelegramMessageEntities = nil): string;
    function ForwardMessage(const AMessage: TTelegramMessage; const ATelegramId: string): string;
    function CopyMessage(const ATargetChat, AFromChat: string; const AMessageId: Integer;
      const AOnSent: TProc<string> = nil; const AKind: TTelegramQueueKind = tqkSend): string; overload;

    procedure SendMessageResulted(const AChatId, AText: string; const AReplyMarkup: TTelegramKeyboardMarkup;
      const AOnSent: TProc<TTelegramMessage>);
    function SendPhotoResulted(const AChatId, APhotoId: string): string;
    procedure EditMessageTextResulted(const AMessage: TTelegramMessage; const AText: string;
      const AReplyMarkup: TTelegramInlineKeyboardMarkup; const AOnSent: TProc<TTelegramMessage>);

    procedure EditMessageMedia(const AMessage: TTelegramMessage; const AMedia: string; const ACaption: string = '';
      const AReplyMarkup: TTelegramInlineKeyboardMarkup = nil; const AOnSent: TProc<string> = nil;
      const AEntities: TTelegramMessageEntities = nil); overload;
    procedure EditMessageMedia(const AMessage: TTelegramMessage; const AStream: TStream; const AFileName: string;
      const ACaption: string = ''; const AReplyMarkup: TTelegramInlineKeyboardMarkup = nil;
      const AEntities: TTelegramMessageEntities = nil); overload;
    procedure EditMessageReplyMarkup(const AMessage: TTelegramMessage;
      const AReplyMarkup: TTelegramInlineKeyboardMarkup);

    procedure DeleteMessage(const AMessage: TTelegramMessage);
    procedure DeleteKeyboard(const AMessage: TTelegramMessage);

    function Url: string;
    class function ExtractPhotoFileId(const AResponse: string): string; static;
    class function IsWrongFileIdResponse(const AResponse: string): Boolean; static;

    property BotToken: string read FBotToken write SetBotToken;
    property BeforeSend: TFunc<string, Boolean> read FBeforeSend write FBeforeSend;
  end;

implementation

uses
  Variants, NetEncoding, Net.Mime, DateUtils, uJSONHelper;

const
  cTelegramBotUrl = 'https://api.telegram.org/bot';
  cPollingHTTPTimeout = 10000;

function CreateTelegramHTTPClient: THTTPClient;
begin
  Result := THTTPClient.Create;
  Result.SecureProtocols := [THTTPSecureProtocol.TLS1, THTTPSecureProtocol.TLS11,
    THTTPSecureProtocol.TLS12, THTTPSecureProtocol.TLS13];
  Result.HandleRedirects := True;
end;

  { TTelegramBot }

procedure TTelegramBot.AnswerCallbackQuery(const ACallbackId: String; const AMessage: string);
var
  vParams: TStringList;
begin
  vParams := TStringList.Create;
  try
    vParams.Append('callback_query_id=' + ACallbackId);
    if AMessage <> '' then
    begin
      vParams.Append('text=' + AMessage);
      vParams.Append('show_alert=true');
    end;

    PostMethodAsync('answerCallbackQuery', vParams, tqkControl, nil);
  finally
    FreeAndNil(vParams);
  end;
end;

procedure TTelegramBot.SetMyCommands(const ACommands: TStringList);
var
  vParams: TStringList;
  vCommandsJSON: TJSONArray;
  vCommandObj: TJSONObject;
  I: Integer;
begin
  vParams := TStringList.Create;
  vCommandsJSON := TJSONArray.Create;
  try
    for I := 0 to ACommands.Count - 1 do
    begin
      vCommandObj := TJSONObject.Create;
      vCommandObj.StoreString('command', ACommands.Names[I]);
      vCommandObj.StoreString('description', ACommands.Values[ACommands.Names[I]]);
      vCommandsJSON.Add(vCommandObj);
    end;
    vParams.Append('commands=' + vCommandsJSON.ToJSON);
    PostMethodAsync('setMyCommands', vParams, tqkControl, nil);
  finally
    FreeAndNil(vCommandsJSON);
    FreeAndNil(vParams);
  end;
end;

procedure TTelegramBot.SetMyDescription(const ADescription, ALanguageCode: string);
var
  vParams: TStringList;
begin
  vParams := TStringList.Create;
  try
    vParams.Append('description=' + ADescription);
    if ALanguageCode <> '' then
      vParams.Append('language_code=' + ALanguageCode);
    PostMethodAsync('setMyDescription', vParams, tqkControl, nil);
  finally
    FreeAndNil(vParams);
  end;
end;

procedure TTelegramBot.SetMyShortDescription(const AShortDescription, ALanguageCode: string);
var
  vParams: TStringList;
begin
  vParams := TStringList.Create;
  try
    vParams.Append('short_description=' + AShortDescription);
    if ALanguageCode <> '' then
      vParams.Append('language_code=' + ALanguageCode);
    PostMethodAsync('setMyShortDescription', vParams, tqkControl, nil);
  finally
    FreeAndNil(vParams);
  end;
end;

function TTelegramBot.CopyMessage(const ATargetChat, AFromChat: string; const AMessageId: Integer;
  const AOnSent: TProc<string>; const AKind: TTelegramQueueKind): string;
var
  vParams: TStringList;
begin
  Result := '';
  vParams := TStringList.Create;
  try
    vParams.Append('chat_id=' + ATargetChat);
    vParams.Append('from_chat_id=' + AFromChat);
    vParams.Append('message_id=' + IntToStr(AMessageId));

    PostMethodAsync('copyMessage', vParams, AKind, nil, AOnSent);
  finally
    FreeAndNil(vParams);
  end;
end;

procedure TTelegramBot.CopyMessage(const ATargetChat: string; const AMessage: TTelegramMessage);
var
  vOnSent: TProc<string>;
begin
  vOnSent :=
    procedure(AResponse: string)
    var
      vAnswer, vResult: TJSONObject;
    begin
      vAnswer := TJSONObject.LoadFromText(AResponse);
      try
        if not Assigned(vAnswer) then
          Exit;
        vResult := vAnswer.ExtractObject('result');
        if not Assigned(vResult) then
          Exit;
        AMessage.MessageId := vResult.ExtractInteger('message_id');
        AMessage.Chat := ATargetChat;
      finally
        FreeAndNil(vAnswer);
      end;
    end;
  CopyMessage(ATargetChat, AMessage.Chat, AMessage.MessageId, vOnSent);
end;

constructor TTelegramBot.Create(const AToken: string);
//var
//  vLogName: string;
begin
  BotToken := AToken;
  FLastUpdate := 0;
  FStartTime := DateTimeToUnix(Now, False);

  FHTTPClient := CreateTelegramHTTPClient;
  FPollingHTTPClient := CreateTelegramHTTPClient;
  FPollingHTTPClient.ConnectionTimeout := cPollingHTTPTimeout;
  FPollingHTTPClient.SendTimeout := cPollingHTTPTimeout;
  FPollingHTTPClient.ResponseTimeout := cPollingHTTPTimeout;

//  try
//    vLogName := GetMe;
//  except
//    vLogName := 'bot_log.txt';
//  end;
//
//  if vLogName = '' then
//    vLogName := 'bot_log.txt';
//
//  if FileExists(vLogName) then
//    FLog := TFileStream.Create(vLogName, fmOpenReadWrite or fmShareDenyNone)
//  else
//    FLog := TFileStream.Create(vLogName, fmCreate or fmOpenWrite or fmShareDenyNone);

//  FLog.Position := FLog.Size;
end;

procedure TTelegramBot.DeleteKeyboard(const AMessage: TTelegramMessage);
var
  vKeyboard: TTelegramInlineKeyboardMarkup;
begin
  vKeyboard := TTelegramInlineKeyboardMarkup.Create;
  try
    EditMessageReplyMarkup(AMessage, vKeyboard);
  finally
    FreeAndNil(vKeyboard);
  end;
end;

procedure TTelegramBot.DeleteMessage(const AMessage: TTelegramMessage);
var
  vParams: TStringList;
begin
  if not Assigned(AMessage) then
    Exit;
  vParams := TStringList.Create;
  try
    vParams.Append('chat_id=' + AMessage.Chat);
    vParams.Append('message_id=' + IntToStr(AMessage.MessageId));
    PostMethodAsync('deleteMessage', vParams, tqkControl);
  finally
    FreeAndNil(vParams);
  end;
end;

destructor TTelegramBot.Destroy;
begin
  FreeAndNil(FPollingHTTPClient);
  FreeAndNil(FHTTPClient);
  FreeAndNil(FLog);

  inherited Destroy;
end;

procedure AddEntitiesParam(const AParams: TStrings; const AName: string;
  const AEntities: TTelegramMessageEntities);
begin
  if Length(AEntities) > 0 then
    AParams.Add(AName + '=' + SerializeTelegramMessageEntities(AEntities));
end;

function TTelegramBot.EditMessageText(const AMessage: TTelegramMessage; const AText: string;
  const AReplyMarkup: TTelegramInlineKeyboardMarkup; const AOnSent: TProc<string>;
  const AEntities: TTelegramMessageEntities): string;
var
  vParams: TStringList;
begin
  Result := '';
  if not Assigned(AMessage) then
    Exit;
  vParams := TStringList.Create;
  try
    vParams.Append('chat_id=' + AMessage.Chat);
    vParams.Append('message_id=' + IntToStr(AMessage.MessageId));
    vParams.Append('text=' + AText);
    AddEntitiesParam(vParams, 'entities', AEntities);
    AMessage.Text := AText;

    PostMethodAsync('editMessageText', vParams, tqkControl, AReplyMarkup, AOnSent);
  finally
    FreeAndNil(vParams);
  end;
end;

procedure TTelegramBot.EditMessageTextResulted(const AMessage: TTelegramMessage; const AText: string;
  const AReplyMarkup: TTelegramInlineKeyboardMarkup; const AOnSent: TProc<TTelegramMessage>);
begin
  if not Assigned(AMessage) then
  begin
    if Assigned(AOnSent) then
      AOnSent(nil);
    Exit;
  end;
  EditMessageText(AMessage, AText, AReplyMarkup,
    procedure(AResponse: string)
    var
      vJSON, vResultObj: TJSONObject;
      vMessage: TTelegramMessage;
    begin
      vMessage := nil;
      vJSON := TJSONObject.LoadFromText(AResponse);
      try
        if Assigned(vJSON) then
        begin
          vResultObj := vJSON.ExtractObject('result');
          if Assigned(vResultObj) then
            vMessage := TTelegramMessage.Create(vResultObj);
        end;
      finally
        FreeAndNil(vJSON);
      end;
      if Assigned(AOnSent) then
        AOnSent(vMessage);
    end);
end;

function TTelegramBot.ForwardMessage(const AMessage: TTelegramMessage; const ATelegramId: string): string;
var
  vParams: TStringList;
begin
  if not Assigned(AMessage) then
    Exit;
  vParams := TStringList.Create;
  try
    vParams.Append('chat_id=' + ATelegramId);
    vParams.Append('from_chat_id=' + AMessage.Chat);
    vParams.Append('message_id=' + IntToStr(AMessage.MessageId));

    Result := PostMethod('forwardMessage', vParams);
  finally
    FreeAndNil(vParams);
  end;
end;

function TTelegramBot.EditMessageCaption(const AMessage: TTelegramMessage; const ACaption: string;
  const AReplyMarkup: TTelegramInlineKeyboardMarkup; const AEntities: TTelegramMessageEntities): string;
var
  vParams: TStringList;
begin
  if not Assigned(AMessage) then
    Exit;
  vParams := TStringList.Create;
  try
    vParams.Append('chat_id=' + AMessage.Chat);
    vParams.Append('message_id=' + IntToStr(AMessage.MessageId));
    vParams.Append('caption=' + ACaption);
    AddEntitiesParam(vParams, 'caption_entities', AEntities);

    Result := PostMethod('editMessageCaption', vParams, AReplyMarkup);
  finally
    FreeAndNil(vParams);
  end;
end;

procedure TTelegramBot.EditMessageMedia(const AMessage: TTelegramMessage; const AMedia: string;
  const ACaption: string; const AReplyMarkup: TTelegramInlineKeyboardMarkup;
  const AOnSent: TProc<string>; const AEntities: TTelegramMessageEntities);
var
  vTargetUrl, vChatId, vReplyMarkupText, vMediaText, vFilePath: string;
  vMessageId: Integer;
  vIsFile: Boolean;
  vMediaJSON: TJSONObject;
begin
  if not Assigned(AMessage) then
    Exit;
  vTargetUrl := FBotUrl + '/editMessageMedia';
  vChatId := AMessage.Chat;
  vMessageId := AMessage.MessageId;
  vReplyMarkupText := '';
  if Assigned(AReplyMarkup) then
    vReplyMarkupText := AReplyMarkup.ToString;

  vIsFile := Pos('.', AMedia) > 0;
  vFilePath := AMedia;
  vMediaJSON := TJSONObject.Create;
  try
    vMediaJSON.StoreString('type', 'photo');
    if ACaption <> '' then
      vMediaJSON.StoreString('caption', ACaption);
    if Length(AEntities) > 0 then
      vMediaJSON.AddPair('caption_entities', TelegramMessageEntitiesToJSON(AEntities));
    if vIsFile then
      vMediaJSON.StoreString('media', 'attach://photo')
    else
      vMediaJSON.StoreString('media', AMedia);
    vMediaText := vMediaJSON.ToJSON;
  finally
    FreeAndNil(vMediaJSON);
  end;

  TTelegramSendQueue.EnqueueWithCallback<string>(
    function: string
    var
      vMPD: TMultipartFormData;
    begin
      Result := '';
      vMPD := TMultipartFormData.Create;
      try
        vMPD.AddField('chat_id', vChatId);
        vMPD.AddField('message_id', IntToStr(vMessageId));
        vMPD.AddField('media', vMediaText);
        if vIsFile then
          vMPD.AddFile('photo', vFilePath);
        if vReplyMarkupText <> '' then
          vMPD.AddField('reply_markup', vReplyMarkupText);
        Result := TTelegramSendQueue.HTTPClient(tqkControl).Post(vTargetUrl, vMPD).ContentAsString;
      finally
        FreeAndNil(vMPD);
      end;
    end,
    AOnSent, tqkControl);
end;

procedure TTelegramBot.EditMessageMedia(const AMessage: TTelegramMessage; const AStream: TStream;
  const AFileName: string; const ACaption: string; const AReplyMarkup: TTelegramInlineKeyboardMarkup;
  const AEntities: TTelegramMessageEntities);
var
  vTargetUrl, vChatId, vReplyMarkupText, vMediaText, vFileName: string;
  vMessageId: Integer;
  vMediaJSON: TJSONObject;
  vOwnedStream: TStream;
begin
  vOwnedStream := AStream;
  if not Assigned(AMessage) then
  begin
    FreeAndNil(vOwnedStream);
    Exit;
  end;
  try
    vTargetUrl := FBotUrl + '/editMessageMedia';
    vChatId := AMessage.Chat;
    vMessageId := AMessage.MessageId;
    vFileName := AFileName;
    vReplyMarkupText := '';
    if Assigned(AReplyMarkup) then
      vReplyMarkupText := AReplyMarkup.ToString;

    vMediaJSON := TJSONObject.Create;
    try
      vMediaJSON.StoreString('type', 'photo');
      if ACaption <> '' then
        vMediaJSON.StoreString('caption', ACaption);
      if Length(AEntities) > 0 then
        vMediaJSON.AddPair('caption_entities', TelegramMessageEntitiesToJSON(AEntities));
      vMediaJSON.StoreString('media', 'attach://photo');
      vMediaText := vMediaJSON.ToJSON;
    finally
      FreeAndNil(vMediaJSON);
    end;
  except
    FreeAndNil(vOwnedStream);
    raise;
  end;

  TTelegramSendQueue.Enqueue(
    procedure
    var
      vMPD: TMultipartFormData;
    begin
      vMPD := TMultipartFormData.Create;
      try
        vMPD.AddStream('photo', vOwnedStream, True, vFileName);
        vMPD.AddField('chat_id', vChatId);
        vMPD.AddField('message_id', IntToStr(vMessageId));
        vMPD.AddField('media', vMediaText);
        if vReplyMarkupText <> '' then
          vMPD.AddField('reply_markup', vReplyMarkupText);
        TTelegramSendQueue.HTTPClient(tqkControl).Post(vTargetUrl, vMPD);
      finally
        FreeAndNil(vMPD);
      end;
    end, tqkControl);
end;

procedure TTelegramBot.EditMessageReplyMarkup(const AMessage: TTelegramMessage;
  const AReplyMarkup: TTelegramInlineKeyboardMarkup);
var
  vParams: TStringList;
begin
  if not Assigned(AMessage) then
    Exit;
  vParams := TStringList.Create;
  try
    vParams.Append('chat_id=' + AMessage.Chat);
    vParams.Append('message_id=' + IntToStr(AMessage.MessageId));

    PostMethodAsync('editMessageReplyMarkup', vParams, tqkControl, AReplyMarkup);
  finally
    FreeAndNil(vParams);
  end;
end;

procedure TTelegramBot.SendDocument(const AChatId, ADocumentId, AText: string;
  const AReplyMarkup: TTelegramKeyboardMarkup; const AEntities: TTelegramMessageEntities);
var
  vParams: TStringList;
begin
  vParams := TStringList.Create;
  try
    vParams.Append('chat_id=' + AChatId);
    vParams.Append('document=' + ADocumentId);
    if Length(AText) > 0 then
      vParams.Append('caption=' + AText);
    AddEntitiesParam(vParams, 'caption_entities', AEntities);
    PostMethodAsync('sendDocument', vParams, tqkSend, AReplyMarkup);
  finally
    FreeAndNil(vParams);
  end;
end;

procedure TTelegramBot.SendFile(const AChatId, AFilename, AText: string; const AOnSent: TProc<string>);
var
  vTargetUrl, vChatId, vText, vFileName: string;
begin
  vTargetUrl := FBotUrl + '/sendDocument';
  vChatId := AChatId;
  vText := AText;
  vFileName := AFilename;

  TTelegramSendQueue.EnqueueWithCallback<string>(
    function: string
    var
      vMPD: TMultipartFormData;
      vFileStream: TFileStream;
    begin
      Result := '';
      vMPD := TMultipartFormData.Create;
      try
        vMPD.AddField('chat_id', vChatId);
        if vText <> '' then
          vMPD.AddField('text', vText);
        vFileStream := TFileStream.Create(vFileName, fmOpenRead or fmShareDenyNone);
        vMPD.AddStream('document', vFileStream, True, ExtractFileName(vFileName));
        Result := TTelegramSendQueue.HTTPClient(tqkSend).Post(vTargetUrl, vMPD).ContentAsString;
      finally
        FreeAndNil(vMPD);
      end;
    end,
    AOnSent, tqkSend);
end;

procedure TTelegramBot.SendMediaGroup(const AChatId: string; const AMedia: TList<string>;
  const AType: TTelegramMediaType; const AText: string; const AOnSent: TProc<string>);
var
  vMediaGroup: TJSONArray;
  vMedia: TJSONObject;
  vMediaId: string;
  vAttachName: string;
  vChatId, vText, vMediaText, vTargetUrl: string;
  vUploadNames, vUploadPaths: TArray<string>;
  I, vUploadCount: Integer;
begin
  if not Assigned(AMedia) or (AMedia.Count < 2) or (AMedia.Count > 10) then
    Exit;
  if not IsSendAllowed(AChatId) then
    Exit;
  vChatId := AChatId;
  vText := AText;
  SetLength(vUploadNames, 0);
  SetLength(vUploadPaths, 0);
  vUploadCount := 0;
  vMediaGroup := TJSONArray.Create;
  try
    I := 0;
    for vMediaId in AMedia do
    begin
      vMedia := TJSONObject.Create;
      case AType of
        tmtPhoto:
          vMedia.StoreString('type', 'photo');
      end;
      if FileExists(vMediaId) then
      begin
        vAttachName := 'album_photo_' + IntToStr(I);
        vMedia.StoreString('media', 'attach://' + vAttachName);
        Inc(vUploadCount);
        SetLength(vUploadNames, vUploadCount);
        SetLength(vUploadPaths, vUploadCount);
        vUploadNames[vUploadCount - 1] := vAttachName;
        vUploadPaths[vUploadCount - 1] := vMediaId;
      end
      else
        vMedia.StoreString('media', vMediaId);
      if (I = 0) and (vText <> '') then
        vMedia.StoreString('caption', vText);
      vMediaGroup.Add(vMedia);
      Inc(I);
    end;
    vMediaText := vMediaGroup.ToJSON;
  finally
    FreeAndNil(vMediaGroup);
  end;

  vTargetUrl := TNetEncoding.Url.Encode(FBotUrl + '/sendMediaGroup', [], [TURLEncoding.TEncodeOption.SpacesAsPlus]);
  TTelegramSendQueue.EnqueueWithCallback<string>(
    function: string
    var
      vMPD: TMultipartFormData;
      J: Integer;
    begin
      Result := '';
      vMPD := TMultipartFormData.Create;
      try
        vMPD.AddField('chat_id', vChatId);
        vMPD.AddField('media', vMediaText);
        for J := 0 to High(vUploadPaths) do
          vMPD.AddFile(vUploadNames[J], vUploadPaths[J]);
        Result := TTelegramSendQueue.HTTPClient(tqkSend).Post(vTargetUrl, vMPD).ContentAsString;
      finally
        FreeAndNil(vMPD);
      end;
    end,
    AOnSent, tqkSend);
end;

procedure TTelegramBot.SendRichMessage(const AChatId: string; const ARichMessage: TRichMessage;
  const AReplyMarkup: TTelegramKeyboardMarkup; const AOnSent: TProc<string>);
var
  vRichMessageText, vTargetUrl, vReplyMarkupText, vChatId: string;
  vAttachments: TRichMessageAttachmentArray;
begin
  if not Assigned(ARichMessage) or not IsSendAllowed(AChatId) then
    Exit;
  vChatId := AChatId;
  vRichMessageText := ARichMessage.ToJSON;
  vAttachments := ARichMessage.Attachments;
  vReplyMarkupText := '';
  if Assigned(AReplyMarkup) then
    vReplyMarkupText := AReplyMarkup.ToString;
  vTargetUrl := TNetEncoding.Url.Encode(FBotUrl + '/sendRichMessage', [], [TURLEncoding.TEncodeOption.SpacesAsPlus]);

  TTelegramSendQueue.EnqueueWithCallback<string>(
    function: string
    var
      vMPD: TMultipartFormData;
      J: Integer;
    begin
      Result := '';
      vMPD := TMultipartFormData.Create;
      try
        vMPD.AddField('chat_id', vChatId);
        vMPD.AddField('rich_message', vRichMessageText);
        if vReplyMarkupText <> '' then
          vMPD.AddField('reply_markup', vReplyMarkupText);
        for J := 0 to High(vAttachments) do
          vMPD.AddFile(vAttachments[J].Name, vAttachments[J].FileName);
        Result := TTelegramSendQueue.HTTPClient(tqkSend).Post(vTargetUrl, vMPD).ContentAsString;
      finally
        FreeAndNil(vMPD);
      end;
    end,
    AOnSent, tqkSend);
end;

function TTelegramBot.SendMessage(const AChatId, AText: string; const AReplyMarkup: TTelegramKeyboardMarkup;
  const AOnSent: TProc<string>; const AKind: TTelegramQueueKind; const AEntities: TTelegramMessageEntities): string;
var
  vParams: TStringList;
begin
  Result := '';
  vParams := TStringList.Create;
  try
    vParams.Append('chat_id=' + AChatId);
    vParams.Append('text=' + AText);
    AddEntitiesParam(vParams, 'entities', AEntities);
    PostMethodAsync('sendMessage', vParams, AKind, AReplyMarkup, AOnSent);
  finally
    FreeAndNil(vParams);
  end;
end;

procedure TTelegramBot.SendMessageResulted(const AChatId, AText: string; const AReplyMarkup: TTelegramKeyboardMarkup;
  const AOnSent: TProc<TTelegramMessage>);
begin
  SendMessage(AChatId, AText, AReplyMarkup,
    procedure(AResponse: string)
    var
      vJSON, vResultObj: TJSONObject;
      vMessage: TTelegramMessage;
    begin
      vMessage := nil;
      vJSON := TJSONObject.LoadFromText(AResponse);
      try
        if Assigned(vJSON) then
        begin
          vResultObj := vJSON.ExtractObject('result');
          if Assigned(vResultObj) then
            vMessage := TTelegramMessage.Create(vResultObj);
        end;
      finally
        FreeAndNil(vJSON);
      end;
      if Assigned(AOnSent) then
        AOnSent(vMessage);
    end);
end;

function TTelegramBot.SendPhotoResulted(const AChatId, APhotoId: string): string;
begin
  Result := ExtractPhotoFileId(SendPhoto(AChatId, APhotoId));
end;

class function TTelegramBot.ExtractPhotoFileId(const AResponse: string): string;
var
  vJSON: TJSONObject;
  vResult: TJSONObject;
  vPhotos: TJSONArray;
begin
  Result := '';
  if AResponse = '' then
    Exit;
  vJSON := nil;
  try
    vJSON := TJSONObject.LoadFromText(AResponse);
    if not Assigned(vJSON) then
      Exit;
    vResult := vJSON.ExtractObject('result');
    if not Assigned(vResult) then
      Exit;
    vPhotos := vResult.ExtractArray('photo');
    if not Assigned(vPhotos) or (vPhotos.Count = 0) then
      Exit;
    Result := TJSONObject(vPhotos.Items[vPhotos.Count - 1]).ExtractString('file_id');
  finally
    FreeAndNil(vJSON);
  end;
end;

class function TTelegramBot.IsWrongFileIdResponse(const AResponse: string): Boolean;
var
  vJSON: TJSONObject;
begin
  Result := False;
  if AResponse = '' then
    Exit;
  vJSON := TJSONObject.LoadFromText(AResponse);
  try
    if not Assigned(vJSON) or vJSON.ExtractBoolean('ok') then
      Exit;
    Result := (vJSON.ExtractInteger('error_code') = 400) and
      (Pos('file identifier', LowerCase(vJSON.ExtractString('description'))) > 0);
  finally
    FreeAndNil(vJSON);
  end;
end;

function TTelegramBot.SendPhoto(const AChatId, APhotoId, AText: string; const AReplyMarkup: TTelegramKeyboardMarkup;
  const ASpoiler: Boolean; const AOnSent: TProc<string>; const AKind: TTelegramQueueKind;
  const AEntities: TTelegramMessageEntities): string;
var
  vTargetUrl, vChatId, vPhotoId, vText, vReplyMarkupText, vEntitiesJSON: string;
  vSpoiler, vIsFile: Boolean;
  vKind: TTelegramQueueKind;
begin
  Result := '';
  if not IsSendAllowed(AChatId) then
    Exit;
  vTargetUrl := FBotUrl + '/sendPhoto';
  vChatId := AChatId;
  vPhotoId := APhotoId;
  vText := AText;
  vEntitiesJSON := SerializeTelegramMessageEntities(AEntities);
  vSpoiler := ASpoiler;
  vIsFile := Pos('.', APhotoId) > 0;
  vReplyMarkupText := '';
  vKind := AKind;
  if Assigned(AReplyMarkup) then
    vReplyMarkupText := AReplyMarkup.ToString;

  TTelegramSendQueue.EnqueueWithCallback<string>(
    function: string
    var
      vMPD: TMultipartFormData;
    begin
      Result := '';
      vMPD := TMultipartFormData.Create;
      try
        vMPD.AddField('chat_id', vChatId);
        vMPD.AddField('has_spoiler', BoolToStr(vSpoiler, True));
        if vText <> '' then
          vMPD.AddField('caption', vText);
        if vEntitiesJSON <> '' then
          vMPD.AddField('caption_entities', vEntitiesJSON);
        if vIsFile then
          vMPD.AddFile('photo', vPhotoId)
        else
          vMPD.AddField('photo', vPhotoId);
        if vReplyMarkupText <> '' then
          vMPD.AddField('reply_markup', vReplyMarkupText);
        Result := TTelegramSendQueue.HTTPClient(vKind).Post(vTargetUrl, vMPD).ContentAsString;
      finally
        FreeAndNil(vMPD);
      end;
    end,
    AOnSent, AKind);
end;

function TTelegramBot.SendPhoto(const AChatId: string; const AStream: TStream; const AFileName, AText: string;
  const AReplyMarkup: TTelegramKeyboardMarkup; const ASpoiler: Boolean; const AOnSent: TProc<string>;
  const AKind: TTelegramQueueKind; const AEntities: TTelegramMessageEntities): string;
var
  vTargetUrl, vChatId, vFileName, vText, vReplyMarkupText, vEntitiesJSON: string;
  vSpoiler: Boolean;
  vOwnedStream: TStream;
  vKind: TTelegramQueueKind;
begin
  Result := '';
  if not IsSendAllowed(AChatId) then
  begin
    AStream.Free;
    Exit;
  end;
  vOwnedStream := AStream;
  try
    vTargetUrl := FBotUrl + '/sendPhoto';
    vChatId := AChatId;
    vFileName := AFileName;
    vText := AText;
    vEntitiesJSON := SerializeTelegramMessageEntities(AEntities);
    vSpoiler := ASpoiler;
    vKind := AKind;
    vReplyMarkupText := '';
    if Assigned(AReplyMarkup) then
      vReplyMarkupText := AReplyMarkup.ToString;
  except
    FreeAndNil(vOwnedStream);
    raise;
  end;

  TTelegramSendQueue.EnqueueWithCallback<string>(
    function: string
    var
      vMPD: TMultipartFormData;
    begin
      vMPD := TMultipartFormData.Create;
      try
        vMPD.AddStream('photo', vOwnedStream, True, vFileName);
        vMPD.AddField('chat_id', vChatId);
        vMPD.AddField('has_spoiler', BoolToStr(vSpoiler, True));
        if vText <> '' then
          vMPD.AddField('caption', vText);
        if vEntitiesJSON <> '' then
          vMPD.AddField('caption_entities', vEntitiesJSON);
        if vReplyMarkupText <> '' then
          vMPD.AddField('reply_markup', vReplyMarkupText);
        Result := TTelegramSendQueue.HTTPClient(vKind).Post(vTargetUrl, vMPD).ContentAsString;
      finally
        FreeAndNil(vMPD);
      end;
    end,
    AOnSent, AKind);
end;

procedure TTelegramBot.SetBotToken(const Value: string);
begin
  FBotToken := Value;
  FBotUrl := cTelegramBotUrl + FBotToken;
end;

function TTelegramBot.Url: string;
begin
  Result := 'https://api.telegram.org/file/bot' + FBotToken;
end;

function TTelegramBot.GetChat(const AChat: string): TTelegramChat;
var
  vParams: TStringList;
  vResult, vChat: TJSONObject;
begin
  Result := nil;
  vResult := nil;
  vParams := TStringList.Create;
  try
    vParams.Append('chat_id=' + AChat);
    vResult := TJSONObject.LoadFromText(PostMethod('getChat', vParams));
    vChat := vResult.ExtractObject('result');
    if Assigned(vChat) then
      Result := TTelegramChat.Create(vChat);
  finally
    FreeAndNil(vParams);
    FreeAndNil(vResult);
  end;
end;

procedure TTelegramBot.GetFile(const AFileId: string; const AOnSent: TProc<string>);
var
  vParams: TStringList;
begin
  vParams := TStringList.Create;
  try
    vParams.Append('file_id=' + AFileId);
    PostMethodAsync('getFile', vParams, tqkControl, nil,
      procedure(AResponse: string)
      var
        vResult, vRes: TJSONObject;
        vFilePath: string;
      begin
        vFilePath := '';
        vResult := TJSONObject.LoadFromText(AResponse);
        try
          if Assigned(vResult) then
          begin
            vRes := vResult.ExtractObject('result');
            if Assigned(vRes) then
              vFilePath := vRes.ExtractString('file_path');
          end;
        finally
          FreeAndNil(vResult);
        end;
        if Assigned(AOnSent) then
          AOnSent(vFilePath);
      end);
  finally
    FreeAndNil(vParams);
  end;
end;

function TTelegramBot.GetMe: string;
var
  vBot, vResult: TJSONObject;
  vParams: TStringList;
begin
  Result := '';
  vResult := nil;
  vParams := TStringList.Create;
  try
    vResult := TJSONObject.LoadFromText(PostMethod('getMe', vParams));
    if Assigned(vResult) then
    begin
      vBot := vResult.ExtractObject('result');
      if Assigned(vBot) then
        Result := vBot.ExtractString('username');
    end;
  finally
    FreeAndNil(vParams);
    FreeAndNil(vResult);
  end;
end;

function TTelegramBot.PostMethod(const AMethodName: String; const AParams: TStringList;
  const AReplyMarkup: TTelegramKeyboardMarkup; AHTTPClient: THTTPClient): string;
var
  vTargetUrl: string;
  vMPD: TMultipartFormData;
  I: Integer;
begin
  Result := '';
  if not IsSendAllowed(AParams.Values['chat_id']) then
    Exit;
  if not Assigned(AHTTPClient) then
    AHTTPClient := FHTTPClient;
  vTargetUrl := FBotUrl + '/' + AMethodName;
  if (AParams.Count = 0) and not Assigned(AReplyMarkup) then
    Exit(AHTTPClient.Get(TNetEncoding.Url.Encode(vTargetUrl, [], [TURLEncoding.TEncodeOption.SpacesAsPlus]))
      .ContentAsString);
  vMPD := TMultipartFormData.Create;
  try
    for I := 0 to AParams.Count - 1 do
      vMPD.AddField(AParams.Names[I], AParams.Values[AParams.Names[I]]);
    if Assigned(AReplyMarkup) then
      vMPD.AddField('reply_markup', AReplyMarkup.ToString);
    Result := AHTTPClient.Post(TNetEncoding.Url.Encode(vTargetUrl, [], [TURLEncoding.TEncodeOption.SpacesAsPlus]), vMPD)
      .ContentAsString;
  finally
    FreeAndNil(vMPD);
  end
end;

procedure TTelegramBot.PostMethodAsync(const AMethodName: string; const AParams: TStringList;
  const AKind: TTelegramQueueKind; const AReplyMarkup: TTelegramKeyboardMarkup; const AOnSent: TProc<string>);
var
  vTargetUrl: string;
  vParamsCopy: TStringList;
  vReplyMarkupText: string;
begin
  if not IsSendAllowed(AParams.Values['chat_id']) then
    Exit;
  vTargetUrl := TNetEncoding.Url.Encode(FBotUrl + '/' + AMethodName, [], [TURLEncoding.TEncodeOption.SpacesAsPlus]);
  vParamsCopy := TStringList.Create;
  vParamsCopy.Assign(AParams);
  vReplyMarkupText := '';
  if Assigned(AReplyMarkup) then
    vReplyMarkupText := AReplyMarkup.ToString;

  TTelegramSendQueue.EnqueueWithCallback<string>(
    function: string
    var
      vMPD: TMultipartFormData;
      I: Integer;
    begin
      Result := '';
      vMPD := TMultipartFormData.Create;
      try
        for I := 0 to vParamsCopy.Count - 1 do
          vMPD.AddField(vParamsCopy.Names[I], vParamsCopy.Values[vParamsCopy.Names[I]]);
        if vReplyMarkupText <> '' then
          vMPD.AddField('reply_markup', vReplyMarkupText);
        Result := TTelegramSendQueue.HTTPClient(AKind).Post(vTargetUrl, vMPD).ContentAsString;
      finally
        FreeAndNil(vMPD);
        vParamsCopy.Free;
      end;
    end,
    AOnSent, AKind);
end;

function TTelegramBot.RequestUpdates(const AParams: TStringList): string;
begin
  Result := PostMethod('getUpdates', AParams, nil, FPollingHTTPClient);
end;

function TTelegramBot.GetUpdate: TJSONObject;
var
  vParams: TStringList;
  vAnswer, vUpdates: TJSONValue;
begin
  Result := nil;
  vAnswer := nil;
  vUpdates := nil;
  vParams := TStringList.Create;
  try
    vParams.Add('offset=' + IntToStr(FLastUpdate));
    vParams.Add('limit=1');
    vParams.Add('timeout=1');
    try
      vAnswer := TJSONObject.ParseJSONValue(RequestUpdates(vParams));
      if (vAnswer is TJSONObject) and (TJSONObject(vAnswer).GetValue('ok') is TJSONTrue) then
        vUpdates := TJSONObject(vAnswer).GetValue('result');
    finally
      DoOnPollResult(vUpdates is TJSONArray);
    end;
    if not (vUpdates is TJSONArray) or (TJSONArray(vUpdates).Count = 0) then
      Exit;
    if not (TJSONArray(vUpdates).Items[0] is TJSONObject) then
      Exit;
    Result := TJSONObject(TJSONArray(vUpdates).Items[0].Clone);
    FLastUpdate := Result.ExtractInteger('update_id') + 1;
  finally
    FreeAndNil(vParams);
    FreeAndNil(vAnswer);
  end;
end;

function TTelegramBot.GetUpdateType(const AUpdate: TJSONObject): TTelegramUpdateType;
begin
  Result := tutNone;
  if not Assigned(AUpdate) then
    Exit;

  if AUpdate.Contains('message') then
    Exit(tutMessage);
  if AUpdate.Contains('callback_query') then
    Exit(tutCallbackQuery);
end;

function TTelegramBot.IsSendAllowed(const AChatId: string): Boolean;
begin
  Result := (AChatId = '') or not Assigned(FBeforeSend) or FBeforeSend(AChatId);
end;

procedure TTelegramBot.DoBeforeDispatchUpdate;
begin
end;

procedure TTelegramBot.DoOnPollResult(ASucceeded: Boolean);
begin
end;

function TTelegramBot.DoOnMessage(const AMessage: TTelegramMessage): Boolean;
begin
  Result := False;
end;

function TTelegramBot.DoOnCallbackQuery(const ACallbackQuery: TTelegramCallbackQuery): Boolean;
begin
  Result := False;
end;

procedure TTelegramBot.ProceedMessage(const AUpdate: TJSONObject);
var
  vMessage: TTelegramMessage;
begin
  vMessage := TTelegramMessage.Create(AUpdate.ExtractObject('message'));
  try
    if vMessage.From.Id <> '' then
      DoOnMessage(vMessage);
  finally
    FreeAndNil(vMessage);
  end;
end;

procedure TTelegramBot.ProceedCallbackQuery(const AUpdate: TJSONObject);
var
  vCallbackQuery: TTelegramCallbackQuery;
begin
  vCallbackQuery := TTelegramCallbackQuery.Create(AUpdate.ExtractObject('callback_query'));
  try
    if DoOnCallbackQuery(vCallbackQuery) then
      AnswerCallbackQuery(vCallbackQuery.Id);
  finally
    FreeAndNil(vCallbackQuery);
  end;
end;

procedure TTelegramBot.Poll;
var
  vUpdate: TJSONObject;
begin
  vUpdate := nil;
  try
    vUpdate := GetUpdate;
    DoBeforeDispatchUpdate;
    case GetUpdateType(vUpdate) of
      tutMessage:
        ProceedMessage(vUpdate);
      tutCallbackQuery:
        ProceedCallbackQuery(vUpdate);
    end;
  finally
    FreeAndNil(vUpdate);
  end;
end;

procedure TTelegramBot.ProcessUpdate(const AUpdate: TJSONObject);
begin
  case GetUpdateType(AUpdate) of
    tutMessage:
      ProceedMessage(AUpdate);
    tutCallbackQuery:
      ProceedCallbackQuery(AUpdate);
  end;
end;

procedure TTelegramBot.StartPolling;
begin
end;

procedure TTelegramBot.SetWebhook(const AUrl: string; const ASecretToken: string; const ACertPath: string);
var
  vTargetUrl: string;
  vMPD: TMultipartFormData;
begin
  vTargetUrl := FBotUrl + '/setWebhook';
  vMPD := TMultipartFormData.Create;
  try
    vMPD.AddField('url', AUrl);
    if ASecretToken <> '' then
      vMPD.AddField('secret_token', ASecretToken);
    if ACertPath <> '' then
      vMPD.AddFile('certificate', ACertPath, 'application/x-pem-file');
    FHTTPClient.Post(vTargetUrl, vMPD);
  finally
    FreeAndNil(vMPD);
  end;
end;

procedure TTelegramBot.DeleteWebhook;
var
  vParams: TStringList;
begin
  vParams := TStringList.Create;
  try
    PostMethod('deleteWebhook', vParams);
  finally
    FreeAndNil(vParams);
  end;
end;

end.
