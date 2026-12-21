import Foundation

/// Interface language, taken from the system language (Settings › General › Language & Region).
enum Lang: String {
    case en, fr, es, de, ja

    static let current: Lang = {
        for identifier in Locale.preferredLanguages {
            let code = Locale(identifier: identifier).language.languageCode?.identifier
                ?? String(identifier.prefix(2))
            if let lang = Lang(rawValue: code) { return lang }
        }
        return .en
    }()
}

func tr(_ en: String, _ fr: String, _ es: String, _ de: String, _ ja: String) -> String {
    switch Lang.current {
    case .en: return en
    case .fr: return fr
    case .es: return es
    case .de: return de
    case .ja: return ja
    }
}

/// Every interface string.
enum S {
    static var ok: String { "OK" }
    static var untitled: String { tr("Untitled", "Sans titre", "Sin título", "Unbenannt", "名称未設定") }
    static var checkUpdates: String { tr("Check for Updates…", "Rechercher des mises à jour…", "Buscar actualizaciones…", "Nach Updates suchen …", "アップデートを確認…") }
    static var cancel: String { tr("Cancel", "Annuler", "Cancelar", "Abbrechen", "キャンセル") }
    static var create: String { tr("Create", "Créer", "Crear", "Erstellen", "作成") }
    static var presetPost: String { tr("Square post", "Post carré", "Post cuadrado", "Quadratischer Post", "正方形の投稿") }
    static var presetPortrait: String { tr("Portrait post", "Post portrait", "Post vertical", "Hochformat-Post", "縦長の投稿") }
    static var presetStory: String { tr("Story", "Story", "Historia", "Story", "ストーリー") }
    static var presetAppStore: String { tr("iPhone App Store", "App Store iPhone", "App Store iPhone", "iPhone App Store", "iPhone App Store") }
    static var presetMacStore: String { tr("Mac App Store", "Mac App Store", "Mac App Store", "Mac App Store", "Mac App Store") }
    static var presetIcon: String { tr("App icon", "Icône d'app", "Icono de app", "App-Symbol", "アプリアイコン") }
    static var presetThumbnail: String { tr("Video thumbnail", "Miniature vidéo", "Miniatura de vídeo", "Video-Vorschaubild", "動画サムネイル") }
    static var presetBanner: String { tr("Banner", "Bannière", "Banner", "Banner", "バナー") }
    static var tplAppStore: String { tr("App Store screenshot", "Capture App Store", "Captura App Store", "App-Store-Screenshot", "App Store スクリーンショット") }
    static var tplQuote: String { tr("Quote", "Citation", "Cita", "Zitat", "引用") }
    static var tplEvent: String { tr("Event story", "Story événement", "Historia de evento", "Event-Story", "イベント告知") }
    static var tplIcon: String { tr("App icon", "Icône d'app", "Icono de app", "App-Symbol", "アプリアイコン") }
    static var tplThumbnail: String { tr("Video thumbnail", "Miniature vidéo", "Miniatura de vídeo", "Video-Vorschaubild", "動画サムネイル") }
    static var tplAppStoreTitle: String { tr("Everything in one place", "Tout au même endroit", "Todo en un solo lugar", "Alles an einem Ort", "すべてをひとつに") }
    static var tplAppStoreSubtitle: String { tr("Drop your screenshot on the screen", "Dépose ta capture sur l'écran", "Suelta tu captura en la pantalla", "Screenshot auf den Bildschirm ziehen", "画面にスクリーンショットをドロップ") }
    static var tplQuoteText: String { tr("Simplicity is the ultimate sophistication.", "La simplicité est la sophistication suprême.", "La simplicidad es la máxima sofisticación.", "Einfachheit ist die höchste Stufe der Vollendung.", "シンプルさは究極の洗練である。") }
    static var tplQuoteAuthor: String { tr("— Leonardo da Vinci", "— Léonard de Vinci", "— Leonardo da Vinci", "— Leonardo da Vinci", "— レオナルド・ダ・ヴィンチ") }
    static var tplEventKicker: String { tr("LIVE ON THE ROOF · ONE NIGHT ONLY", "EN DIRECT SUR LE TOIT · UN SOIR SEULEMENT", "EN VIVO EN LA AZOTEA · UNA NOCHE", "LIVE AUF DEM DACH · NUR EINE NACHT", "屋上ライブ · 一夜限り") }
    static var tplEventTitle: String { tr("Summer Sessions", "Sessions d'été", "Sesiones de verano", "Sommer-Sessions", "サマーセッション") }
    static var tplEventDetails: String { tr("Friday 8 pm · Sky terrace · Free entry", "Vendredi 20 h · Terrasse · Entrée libre", "Viernes 20 h · Terraza · Entrada libre", "Freitag 20 Uhr · Dachterrasse · Eintritt frei", "金曜 20時 · スカイテラス · 入場無料") }
    static var tplThumbTitle: String { tr("I rebuilt my desk setup", "J'ai refait mon setup", "Rehice mi escritorio", "Mein neues Desk-Setup", "デスク環境を作り直した") }
    static var tplThumbSubtitle: String { tr("Episode 12", "Épisode 12", "Episodio 12", "Folge 12", "第12話") }
    static var errBadImage: String { tr("This image can't be read.", "Cette image est illisible.", "No se puede leer esta imagen.", "Dieses Bild kann nicht gelesen werden.", "この画像は読み込めません。") }
    static var errNoSubject: String { tr("No subject was found in this image.", "Aucun sujet n'a été trouvé dans cette image.", "No se encontró ningún sujeto.", "Kein Motiv im Bild gefunden.", "被写体が見つかりませんでした。") }
    static var templates: String { tr("Templates", "Modèles", "Plantillas", "Vorlagen", "テンプレート") }
    static var addText: String { tr("Text", "Texte", "Texto", "Text", "テキスト") }
    static var addShape: String { tr("Shape", "Forme", "Forma", "Form", "図形") }
    static var addImage: String { tr("Image", "Image", "Imagen", "Bild", "画像") }
    static var removeBackground: String { tr("Remove Background", "Supprimer l'arrière-plan", "Quitar fondo", "Hintergrund entfernen", "背景を削除") }
    static var palettes: String { tr("Palettes", "Palettes", "Paletas", "Paletten", "パレット") }
    static var zoomOut: String { tr("Zoom Out", "Dézoomer", "Alejar", "Verkleinern", "縮小") }
    static var zoomIn: String { tr("Zoom In", "Zoomer", "Acercar", "Vergrößern", "拡大") }
    static var exportStoreSizes: String { tr("Export All App Store Sizes…", "Exporter toutes les tailles App Store…", "Exportar todos los tamaños de App Store…", "Alle App-Store-Größen exportieren …", "App Store の全サイズで書き出す…") }
    static var exportStoreSizesHelp: String { tr("One PNG per size App Store Connect asks for (iPhone, iPad or Mac, after the design's shape), without transparency.", "Un PNG par taille demandée par App Store Connect (iPhone, iPad ou Mac, selon la forme du design), sans transparence.", "Un PNG por tamaño que pide App Store Connect (iPhone, iPad o Mac, según la forma), sin transparencia.", "Ein PNG pro von App Store Connect verlangter Größe (iPhone, iPad oder Mac, je nach Form), ohne Transparenz.", "App Store Connect が求める各サイズの PNG（形に応じて iPhone・iPad・Mac）を透明なしで書き出します。") }
    static var exportHere: String { tr("Export Here", "Exporter ici", "Exportar aquí", "Hier exportieren", "ここに書き出す") }
    static func storeSizesMessage(_ sizes: String) -> String { tr("Sizes: \(sizes)", "Tailles : \(sizes)", "Tamaños: \(sizes)", "Größen: \(sizes)", "サイズ：\(sizes)") }
    static func storeSizesFailed(_ n: Int) -> String { tr("\(n) size(s) could not be exported", "\(n) taille(s) n'ont pas pu être exportée(s)", "No se pudieron exportar \(n) tamaño(s)", "\(n) Größe(n) konnten nicht exportiert werden", "\(n) サイズを書き出せませんでした") }
    static var alignLeft: String { tr("Align left", "Aligner à gauche", "Alinear a la izquierda", "Links ausrichten", "左揃え") }
    static var alignCenterX: String { tr("Center horizontally", "Centrer horizontalement", "Centrar horizontalmente", "Horizontal zentrieren", "左右中央") }
    static var alignRight: String { tr("Align right", "Aligner à droite", "Alinear a la derecha", "Rechts ausrichten", "右揃え") }
    static var alignTop: String { tr("Align top", "Aligner en haut", "Alinear arriba", "Oben ausrichten", "上揃え") }
    static var alignCenterY: String { tr("Center vertically", "Centrer verticalement", "Centrar verticalmente", "Vertikal zentrieren", "上下中央") }
    static var alignBottom: String { tr("Align bottom", "Aligner en bas", "Alinear abajo", "Unten ausrichten", "下揃え") }
    static var export: String { tr("Export", "Exporter", "Exportar", "Exportieren", "書き出す") }
    static var exportPNG: String { tr("Export as PNG…", "Exporter en PNG…", "Exportar como PNG…", "Als PNG exportieren …", "PNG で書き出す…") }
    static var exportJPEG: String { tr("Export as JPEG…", "Exporter en JPEG…", "Exportar como JPEG…", "Als JPEG exportieren …", "JPEG で書き出す…") }
    static var copyImage: String { tr("Copy as Image", "Copier comme image", "Copiar como imagen", "Als Bild kopieren", "画像としてコピー") }
    static var textLayerName: String { tr("Text", "Texte", "Texto", "Text", "テキスト") }
    static var textPlaceholder: String { tr("Your text", "Ton texte", "Tu texto", "Dein Text", "テキスト") }
    static var removingBackground: String { tr("Removing the background…", "Suppression de l'arrière-plan…", "Quitando el fondo…", "Hintergrund wird entfernt …", "背景を削除中…") }
    static var removeBackgroundFailed: String { tr("The background couldn't be removed", "Impossible de supprimer l'arrière-plan", "No se pudo quitar el fondo", "Hintergrund konnte nicht entfernt werden", "背景を削除できませんでした") }
    static var pastedImage: String { tr("Pasted image", "Image collée", "Imagen pegada", "Eingefügtes Bild", "貼り付けた画像") }
    static var layers: String { tr("Layers", "Calques", "Capas", "Ebenen", "レイヤー") }
    static var noLayers: String { tr("Add text, a shape or an image with the toolbar, or drop an image on the canvas.", "Ajoute du texte, une forme ou une image avec la barre d'outils, ou dépose une image sur le canevas.", "Añade texto, una forma o una imagen, o suelta una imagen en el lienzo.", "Füge Text, eine Form oder ein Bild hinzu oder ziehe ein Bild auf die Fläche.", "ツールバーから追加するか、画像をキャンバスにドロップしてください。") }
    static var duplicate: String { tr("Duplicate", "Dupliquer", "Duplicar", "Duplizieren", "複製") }
    static var bringToFront: String { tr("Bring to Front", "Mettre au premier plan", "Traer al frente", "Nach vorne", "最前面へ") }
    static var sendToBack: String { tr("Send to Back", "Mettre à l'arrière-plan", "Enviar al fondo", "Nach hinten", "最背面へ") }
    static var delete: String { tr("Delete", "Supprimer", "Eliminar", "Löschen", "削除") }
    static var newDesign: String { tr("New design", "Nouveau design", "Nuevo diseño", "Neues Design", "新しいデザイン") }
    static var blankCanvas: String { tr("Blank canvas", "Canevas vide", "Lienzo en blanco", "Leere Fläche", "白紙のキャンバス") }
    static var customSize: String { tr("Custom size", "Taille personnalisée", "Tamaño personalizado", "Eigene Größe", "カスタムサイズ") }
    static var canvasHeader: String { tr("Canvas", "Canevas", "Lienzo", "Fläche", "キャンバス") }
    static var size: String { tr("Size", "Taille", "Tamaño", "Größe", "サイズ") }
    static var background: String { tr("Background", "Arrière-plan", "Fondo", "Hintergrund", "背景") }
    static var canvasTip: String { tr("Drop images on the canvas, or paste them with ⌘V. Dropped on a template's screen, a screenshot takes its place.", "Dépose des images sur le canevas, ou colle-les avec ⌘V. Déposée sur l'écran d'un modèle, une capture prend sa place.", "Suelta imágenes en el lienzo o pégalas con ⌘V. Sobre la pantalla de una plantilla, la captura ocupa su lugar.", "Ziehe Bilder auf die Fläche oder füge sie mit ⌘V ein. Auf dem Bildschirm einer Vorlage ersetzt ein Screenshot ihn.", "画像をドロップするか ⌘V で貼り付け。テンプレートの画面に置くとそこに収まります。") }
    static var layerHeader: String { tr("Layer", "Calque", "Capa", "Ebene", "レイヤー") }
    static var name: String { tr("Name", "Nom", "Nombre", "Name", "名前") }
    static var rotation: String { tr("Rotation", "Rotation", "Rotación", "Drehung", "回転") }
    static var opacity: String { tr("Opacity", "Opacité", "Opacidad", "Deckkraft", "不透明度") }
    static var cornerRadius: String { tr("Corners", "Coins", "Esquinas", "Ecken", "角の丸み") }
    static var shadow: String { tr("Shadow", "Ombre", "Sombra", "Schatten", "影") }
    static var color: String { tr("Color", "Couleur", "Color", "Farbe", "色") }
    static var blurRadius: String { tr("Blur", "Flou", "Desenfoque", "Unschärfe", "ぼかし") }
    static var offset: String { tr("Offset", "Décalage", "Desplazamiento", "Versatz", "オフセット") }
    static var textHeader: String { tr("Text", "Texte", "Texto", "Text", "テキスト") }
    static var font: String { tr("Font", "Police", "Fuente", "Schrift", "フォント") }
    static var fontStandard: String { tr("System", "Système", "Sistema", "System", "システム") }
    static var fontRounded: String { tr("Rounded", "Arrondie", "Redondeada", "Abgerundet", "丸ゴシック") }
    static var fontSerif: String { tr("Serif", "Serif", "Serif", "Serif", "セリフ") }
    static var fontMono: String { tr("Monospaced", "Chasse fixe", "Monoespaciada", "Festbreite", "等幅") }
    static var weight: String { tr("Weight", "Graisse", "Grosor", "Stärke", "太さ") }
    static var weightLight: String { tr("Light", "Light", "Fina", "Leicht", "細") }
    static var weightRegular: String { tr("Regular", "Normal", "Normal", "Normal", "標準") }
    static var weightMedium: String { tr("Medium", "Medium", "Media", "Mittel", "中") }
    static var weightSemibold: String { tr("Semibold", "Demi-gras", "Seminegrita", "Halbfett", "やや太") }
    static var weightBold: String { tr("Bold", "Gras", "Negrita", "Fett", "太") }
    static var weightHeavy: String { tr("Heavy", "Extra-gras", "Extra negrita", "Extrafett", "極太") }
    static var textSize: String { tr("Size", "Taille", "Tamaño", "Größe", "サイズ") }
    static var alignment: String { tr("Alignment", "Alignement", "Alineación", "Ausrichtung", "配置") }
    static var shapeHeader: String { tr("Shape", "Forme", "Forma", "Form", "図形") }
    static var shapeKind: String { tr("Kind", "Type", "Tipo", "Art", "種類") }
    static var strokeWidth: String { tr("Border", "Bordure", "Borde", "Rahmen", "枠線") }
    static var strokeColor: String { tr("Border color", "Couleur de la bordure", "Color del borde", "Rahmenfarbe", "枠線の色") }
    static var imageHeader: String { tr("Image", "Image", "Imagen", "Bild", "画像") }
    static var exposure: String { tr("Exposure", "Exposition", "Exposición", "Belichtung", "露出") }
    static var contrast: String { tr("Contrast", "Contraste", "Contraste", "Kontrast", "コントラスト") }
    static var saturation: String { tr("Saturation", "Saturation", "Saturación", "Sättigung", "彩度") }
    static var warmth: String { tr("Warmth", "Chaleur", "Calidez", "Wärme", "暖かさ") }
    static var blur: String { tr("Blur", "Flou", "Desenfoque", "Unschärfe", "ぼかし") }
    static var resetAdjustments: String { tr("Reset", "Réinitialiser", "Restablecer", "Zurücksetzen", "リセット") }
    static var replaceImage: String { tr("Replace Image…", "Remplacer l'image…", "Reemplazar imagen…", "Bild ersetzen …", "画像を置き換え…") }
    static var originalProportions: String { tr("Original Proportions", "Proportions d'origine", "Proporciones originales", "Originalproportionen", "元の比率") }
    static var gradient: String { tr("Gradient", "Dégradé", "Degradado", "Verlauf", "グラデーション") }
    static var colorStart: String { tr("Start color", "Couleur de départ", "Color inicial", "Startfarbe", "開始色") }
    static var colorEnd: String { tr("End color", "Couleur de fin", "Color final", "Endfarbe", "終了色") }
    static var angle: String { tr("Angle", "Angle", "Ángulo", "Winkel", "角度") }

    static func shapeName(_ kind: ShapeKind) -> String {
        switch kind {
        case .rectangle: return tr("Rectangle", "Rectangle", "Rectángulo", "Rechteck", "長方形")
        case .ellipse: return tr("Ellipse", "Ellipse", "Elipse", "Ellipse", "楕円")
        case .capsule: return tr("Capsule", "Capsule", "Cápsula", "Kapsel", "カプセル")
        }
    }
}
