unit uRichMessage;

interface

uses
  System.Generics.Collections, JSON;

type
  TRichMessageMediaType = (trmtPhoto, trmtVideo, trmtAudio, trmtDocument);

  TRichMessageAttachment = record
    Name: string;
    FileName: string;
  end;
  TRichMessageAttachmentArray = TArray<TRichMessageAttachment>;

  TRichMessage = class
  private
    FHTML: string;
    FMedia: TJSONArray;
    FAttachments: TList<TRichMessageAttachment>;
    function GetAttachments: TRichMessageAttachmentArray;
    procedure AppendHTML(const AHTML: string);
    procedure AddPhotoInternal(const APhoto: string);
  public
    constructor Create;
    destructor Destroy; override;

    procedure AddHTML(const AHTML: string);
    procedure AddParagraph(const AText: string);
    function AddMediaReference(const AType: TRichMessageMediaType; const ASource: string): string;
    procedure AddPhoto(const APhoto: string);
    procedure AddSlideshow(const APhotos: TList<string>);
    function ToJSON: string;

    property Attachments: TRichMessageAttachmentArray read GetAttachments;
  end;

implementation

uses
  System.SysUtils, uJSONHelper;

const
  cMaxRichMessageMedia = 50;

constructor TRichMessage.Create;
begin
  inherited Create;
  FHTML := '';
  FMedia := TJSONArray.Create;
  FAttachments := TList<TRichMessageAttachment>.Create;
end;

destructor TRichMessage.Destroy;
begin
  FreeAndNil(FAttachments);
  FreeAndNil(FMedia);
  inherited;
end;

function TRichMessage.GetAttachments: TRichMessageAttachmentArray;
begin
  Result := FAttachments.ToArray;
end;

procedure TRichMessage.AppendHTML(const AHTML: string);
begin
  if FHTML <> '' then
    FHTML := FHTML + #13#10;
  FHTML := FHTML + AHTML;
end;

procedure TRichMessage.AddHTML(const AHTML: string);
begin
  AppendHTML(AHTML);
end;

procedure TRichMessage.AddParagraph(const AText: string);
var
  I: Integer;
  vHTML: string;
begin
  vHTML := '<p>';
  for I := 1 to Length(AText) do
  begin
    case AText[I] of
      '&': vHTML := vHTML + '&amp;';
      '<': vHTML := vHTML + '&lt;';
      '>': vHTML := vHTML + '&gt;';
      #13: ;
      #10: vHTML := vHTML + '<br/>';
    else
      vHTML := vHTML + AText[I];
    end;
  end;
  AppendHTML(vHTML + '</p>');
end;

procedure TRichMessage.AddPhotoInternal(const APhoto: string);
var
  vMediaReference: string;
begin
  vMediaReference := AddMediaReference(trmtPhoto, APhoto);
  AppendHTML('<img src="' + vMediaReference + '"/>');
end;

procedure TRichMessage.AddPhoto(const APhoto: string);
begin
  AddPhotoInternal(APhoto);
end;

function TRichMessage.AddMediaReference(const AType: TRichMessageMediaType; const ASource: string): string;
var
  vMedia, vMediaItem: TJSONObject;
  vMediaType, vReferenceId, vAttachName, vMediaValue: string;
  vAttachment: TRichMessageAttachment;
  vMediaIndex: Integer;
begin
  if ASource = '' then
    raise EArgumentException.Create('Rich Message media source must not be empty.');
  if FMedia.Count >= cMaxRichMessageMedia then
    raise EArgumentOutOfRangeException.CreateFmt('Rich Message supports up to %d media items.',
      [cMaxRichMessageMedia]);
  case AType of
    trmtPhoto: vMediaType := 'photo';
    trmtVideo: vMediaType := 'video';
    trmtAudio: vMediaType := 'audio';
    trmtDocument: vMediaType := 'document';
  end;

  vMediaIndex := FMedia.Count;
  vReferenceId := 'rich_media_' + IntToStr(vMediaIndex);
  Result := 'tg://' + vMediaType + '?id=' + vReferenceId;
  vMediaValue := ASource;
  if FileExists(ASource) then
  begin
    vAttachName := 'rich_message_media_' + IntToStr(vMediaIndex);
    vMediaValue := 'attach://' + vAttachName;
    vAttachment.Name := vAttachName;
    vAttachment.FileName := ASource;
    FAttachments.Add(vAttachment);
  end;

  vMedia := TJSONObject.Create;
  vMedia.StoreString('type', vMediaType);
  vMedia.StoreString('media', vMediaValue);
  vMediaItem := TJSONObject.Create;
  vMediaItem.StoreString('id', vReferenceId);
  vMediaItem.AddPair('media', vMedia);
  FMedia.Add(vMediaItem);
end;

procedure TRichMessage.AddSlideshow(const APhotos: TList<string>);
var
  I: Integer;
begin
  if not Assigned(APhotos) or (APhotos.Count = 0) then
    Exit;
  if APhotos.Count > cMaxRichMessageMedia - FMedia.Count then
    raise EArgumentOutOfRangeException.CreateFmt('Rich Message supports up to %d media items.',
      [cMaxRichMessageMedia]);
  for I := 0 to APhotos.Count - 1 do
    if APhotos[I] = '' then
      raise EArgumentException.Create('Rich Message slideshow contains an empty photo source.');

  if APhotos.Count = 1 then
  begin
    AddPhotoInternal(APhotos[0]);
    Exit;
  end;

  AppendHTML('<tg-slideshow>');
  for I := 0 to APhotos.Count - 1 do
    AddPhotoInternal(APhotos[I]);
  AppendHTML('</tg-slideshow>');
end;

function TRichMessage.ToJSON: string;
var
  vRichMessage: TJSONObject;
begin
  vRichMessage := TJSONObject.Create;
  try
    vRichMessage.StoreString('html', FHTML);
    if FMedia.Count > 0 then
      vRichMessage.AddPair('media', TJSONArray(FMedia.Clone));
    Result := vRichMessage.ToJSON;
  finally
    FreeAndNil(vRichMessage);
  end;
end;

end.
