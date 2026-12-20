import UIKit
import UniformTypeIdentifiers

private func paper(_ v:UITextView){
    v.backgroundColor = .clear; v.textColor = Night.white; v.tintColor = Night.teal
    v.textContainerInset = UIEdgeInsets(top:10,left:16,bottom:28,right:16)
    v.font = Face.manrope.font(.text); v.alwaysBounceVertical = true; v.adjustsFontForContentSizeCategory = true
}
private func titleLabel(_ song:Song)->UILabel {
    let l = Night.label(29,.bold); l.text = song.name; l.font = song.titleFace.font(.heading); l.numberOfLines = 2; l.accessibilityTraits.insert(.header); return l
}
final class Reader:UIViewController {
    private let book:Notebook,id:UUID
    init(_ book:Notebook,_ id:UUID){self.book = book; self.id = id; super.init(nibName:nil,bundle:nil)}
    required init?(coder:NSCoder){fatalError()}
    override func viewDidLoad(){
        super.viewDidLoad(); sky(); title = "Текст"
        guard let song = book.songs.first(where:{$0.id == id}) else{return}
        let head = titleLabel(song),stamp = Night.label(13,.regular,Night.muted),body = UITextView()
        stamp.text = (song.manualDate?.formatted ?? Night.day.string(from:song.composed)) + "  ·  Два касания для правки"
        stamp.numberOfLines = 0
        paper(body); body.isEditable = false; body.isSelectable = false; body.accessibilityLabel = "Текст записи"; body.attributedText = RichText.render(song.lyrics,allowPhotos:song.kind == .moment)
        let tap = UITapGestureRecognizer(target:self,action:#selector(edit)); tap.numberOfTapsRequired = 2; body.addGestureRecognizer(tap)
        body.accessibilityHint = "Дважды коснись текста для правки"
        body.accessibilityCustomActions = [UIAccessibilityCustomAction(name:"Редактировать текст",target:self,selector:#selector(accessibleEdit(_:)))]
        let editAction = UIBarButtonItem(title:nil,image:UIImage(systemName:"ellipsis.circle"),primaryAction:nil,menu: UIMenu(children:[UIAction(title:"Редактировать текст"){ [weak self] _ in self?.edit() }]))
        editAction.accessibilityLabel = "Действия с записью"; navigationItem.rightBarButtonItem = editAction
        [head,stamp,body].forEach{view.addSubview($0); $0.translatesAutoresizingMaskIntoConstraints = false}
        let g = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([head.topAnchor.constraint(equalTo:g.topAnchor,constant:20),head.leadingAnchor.constraint(equalTo:g.leadingAnchor,constant:20),head.trailingAnchor.constraint(equalTo:g.trailingAnchor,constant:-20),stamp.leadingAnchor.constraint(equalTo:head.leadingAnchor),stamp.topAnchor.constraint(equalTo:head.bottomAnchor,constant:6),stamp.trailingAnchor.constraint(equalTo:head.trailingAnchor),body.topAnchor.constraint(equalTo:stamp.bottomAnchor,constant:13),body.leadingAnchor.constraint(equalTo:g.leadingAnchor),body.trailingAnchor.constraint(equalTo:g.trailingAnchor),body.bottomAnchor.constraint(equalTo:g.bottomAnchor)])
    }
    @objc private func accessibleEdit(_ action:UIAccessibilityCustomAction)->Bool { edit(); return true }
    @objc private func edit(){if let song = book.songs.first(where:{$0.id == id}){navigationController?.pushViewController(Editor(book,song),animated:true)}}
}
final class PlainPasteText:UITextView {
    override func paste(_ sender:Any?){if let plain = UIPasteboard.general.string { insertText(plain) }}
}
final class Editor:UIViewController,UITextViewDelegate,UIDocumentPickerDelegate{
    private let book:Notebook,song:Song,body = PlainPasteText(),hint = Night.label(17,.regular,Night.muted)
    private let faceButton = UIButton(type:.system),hueButton = UIButton(type:.system),levelButton = UIButton(type:.system)
    private let photosButton = UIButton(type:.system)
    private var draftPhotos = Set<UUID>()
    private var importPosition = 0
    private var importingPhoto = false
    private let photoSpinner = UIActivityIndicatorView(style:.medium)
    private let record = RecordControl(frame:.zero)
    private lazy var recordItem = UIBarButtonItem(customView:record)
    private lazy var saveItem:UIBarButtonItem = {
        let b = UIBarButtonItem(image:UIImage(systemName:"checkmark.circle.fill"),style:.done,target:self,action:#selector(save))
        b.accessibilityLabel = "Сохранить текст"; b.tintColor = Night.green
        return b
    }()
    private var changing = false,dirty = false,insertionStyle:Ink?,insertionAt:NSRange?,expectedCaret:Int?
    init(_ book:Notebook,_ song:Song){self.book = book; self.song = song; super.init(nibName:nil,bundle:nil)}
    required init?(coder:NSCoder){fatalError()}
    override func viewDidLoad(){
        super.viewDidLoad(); sky(); title = "Редактор"; refreshPlayback()
        NotificationCenter.default.addObserver(self,selector:#selector(refreshPlayback),name:Music.changed,object:Music.shared)
        let back = UIBarButtonItem(image:UIImage(systemName:"chevron.backward"),style:.plain,target:self,action:#selector(leave))
        back.accessibilityLabel = "Назад"; navigationItem.leftBarButtonItem = back
        let head = titleLabel(song)
        paper(body); body.accessibilityLabel = "Текст песни"; body.allowsEditingTextAttributes = false
        body.autocapitalizationType = .none; body.autocorrectionType = .no; body.spellCheckingType = .no
        body.smartQuotesType = .no; body.smartDashesType = .no; body.smartInsertDeleteType = .no
        if #available(iOS 17.0, *) { body.inlinePredictionType = .no }
        body.keyboardDismissMode = .interactive
        body.attributedText = RichText.render(song.lyrics,allowPhotos:song.kind == .moment); body.typingAttributes = Ink().attrs; body.delegate = self
        hint.text = "Начни с первой строки…"; hint.isUserInteractionEnabled = false; hint.isAccessibilityElement = false
        hint.numberOfLines = 0; body.addSubview(hint); hint.translatesAutoresizingMaskIntoConstraints = false; hint.isHidden = !song.lyrics.text.isEmpty
        let band = UIView(); band.backgroundColor = Night.panel
        let tools = UIStackView(); tools.axis = .horizontal; tools.distribution = .fillProportionally; tools.spacing = 4; tools.alignment = .center
        let down = UIButton(type:.system); down.setImage(UIImage(systemName:"keyboard.chevron.compact.down"),for:.normal)
        down.accessibilityLabel = "Скрыть клавиатуру"; down.addTarget(self,action:#selector(dismissKeyboard),for:.touchUpInside)
        for (b,label) in [(faceButton,"Шрифт"),(hueButton,"Цвет"),(levelButton,"Стиль")]{
            b.setTitle(label,for:.normal); b.titleLabel?.font = .systemFont(ofSize:14,weight:.semibold)
            b.accessibilityLabel = label; b.showsMenuAsPrimaryAction = true; b.heightAnchor.constraint(greaterThanOrEqualToConstant:44).isActive = true; tools.addArrangedSubview(b)
        }
        if song.kind == .moment {
            photosButton.setImage(UIImage(systemName:"photo.on.rectangle"),for:.normal); photosButton.accessibilityLabel = "Фото момента"
            photosButton.showsMenuAsPrimaryAction = true; photosButton.heightAnchor.constraint(greaterThanOrEqualToConstant:44).isActive = true
            tools.addArrangedSubview(photosButton)
        }
        tools.addArrangedSubview(down); down.widthAnchor.constraint(greaterThanOrEqualToConstant:44).isActive = true; down.heightAnchor.constraint(greaterThanOrEqualToConstant:44).isActive = true
        band.addSubview(tools); tools.translatesAutoresizingMaskIntoConstraints = false
        for v in [head,body,band] as [UIView]{view.addSubview(v); v.translatesAutoresizingMaskIntoConstraints = false}
        let g = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([head.topAnchor.constraint(equalTo:g.topAnchor,constant:12),head.leadingAnchor.constraint(equalTo:g.leadingAnchor,constant:20),head.trailingAnchor.constraint(equalTo:g.trailingAnchor,constant:-20),body.topAnchor.constraint(equalTo:head.bottomAnchor,constant:8),body.leadingAnchor.constraint(equalTo:g.leadingAnchor),body.trailingAnchor.constraint(equalTo:g.trailingAnchor),body.bottomAnchor.constraint(equalTo:band.topAnchor),band.leadingAnchor.constraint(equalTo:view.leadingAnchor),band.trailingAnchor.constraint(equalTo:view.trailingAnchor),band.bottomAnchor.constraint(equalTo:view.keyboardLayoutGuide.topAnchor),tools.topAnchor.constraint(equalTo:band.topAnchor,constant:2),tools.bottomAnchor.constraint(equalTo:band.bottomAnchor,constant:-2),tools.leadingAnchor.constraint(equalTo:band.leadingAnchor,constant:10),tools.trailingAnchor.constraint(equalTo:band.trailingAnchor,constant:-10),tools.heightAnchor.constraint(greaterThanOrEqualToConstant:44),hint.leadingAnchor.constraint(equalTo:body.frameLayoutGuide.leadingAnchor,constant:21),hint.trailingAnchor.constraint(lessThanOrEqualTo:body.frameLayoutGuide.trailingAnchor,constant:-20),hint.topAnchor.constraint(equalTo:body.contentLayoutGuide.topAnchor,constant:10)])
        updateMenus()
    }
    @objc private func refreshPlayback(){
        let hasTrack = Music.shared.selected != nil; record.update()
        if navigationItem.rightBarButtonItems?.count != (hasTrack ? 2 : 1) {
            navigationItem.rightBarButtonItems = hasTrack ? [saveItem,recordItem] : [saveItem]
        }
    }
    private var active:Ink {
        if body.selectedRange.length > 0,body.selectedRange.location < body.textStorage.length {
            return Ink(attrs:body.textStorage.attributes(at:body.selectedRange.location,effectiveRange:nil))
        }
        return insertionStyle ?? Ink(attrs:body.typingAttributes)
    }
    private func updateMenus(){
        let ink = active
        func fontAction(_ face:Face)->UIAction{
            UIAction(title:face.title,state:ink.face == face ? .on : .off){[weak self] _ in self?.apply{$0.face = face}}
        }
        var faces:[UIMenuElement] = Face.allBundled.map { fontAction($0) }
        let custom = FontShelf.shared.fonts.map{fontAction(.imported($0.id))}
        if !custom.isEmpty {faces.append(UIMenu(title:"Свои шрифты",image:UIImage(systemName:"textformat"),children:custom))}
        faceButton.menu = UIMenu(title:"Шрифт",children:faces)
        let colors:[UIMenuElement] = Hue.allCases.map { hue in
            UIAction(title:hue.title,image:UIImage(systemName:"circle.fill")?.withTintColor(hue.color,renderingMode:.alwaysOriginal),state:ink.hue == hue ? .on : .off){[weak self] _ in self?.apply{$0.hue = hue}}
        }
        let finishes:[UIMenuElement] = [(Finish.plain,"Обычный"),(.glow,"Свечение"),(.rainbow,"Радуга"),(.rainbowGlow,"Сияющая радуга")].map { finish,label in
            UIAction(title:label,state:ink.finish == finish ? .on : .off){[weak self] _ in self?.apply{$0.finish = finish}}
        }
        hueButton.menu = UIMenu(title:"Цвет текста",children:[UIMenu(title:"Оттенок",children:colors), UIMenu(title:"Эффект",children:finishes)])
        refreshPhotosMenu()
        levelButton.menu = UIMenu(title:"Стиль текста",children:[(Level.heading,"Заголовок"),(Level.text,"Текст")].map { level,label in
            UIAction(title:label,state:ink.level == level ? .on : .off){[weak self] _ in self?.apply{$0.level = level}}
        })
        faceButton.accessibilityValue = ink.face.title; hueButton.accessibilityValue = ink.hue.title
        levelButton.accessibilityValue = ink.level == .heading ? "Заголовок" : "Текст"; hueButton.tintColor = ink.hue.color
    }
    private func apply(_ transform:(inout Ink)->Void){
        let range = body.selectedRange,storage = body.textStorage
        guard range.location != NSNotFound,range.location <= storage.length,range.length <= storage.length-range.location else{return}
        changing = true
        if range.length > 0 {
            var edits:[(NSRange,Ink)] = []
            storage.enumerateAttributes(in:range){attrs,r,_ in guard attrs[.attachment] == nil else { return }; var k = Ink(attrs:attrs); transform(&k); if let last = edits.last, last.1 == k && NSMaxRange(last.0) == r.location { edits[edits.count-1].0.length += r.length } else { edits.append((r,k)) }}
            storage.beginEditing(); for (r,ink) in edits {RichText.style(ink,on:storage,range:r)}; storage.endEditing()
            body.selectedRange = range; dirty = true
        } else {
            var ink = active; transform(&ink)
            insertionStyle = ink; insertionAt = range; expectedCaret = nil; body.typingAttributes = ink.attrs
        }
        changing = false; updateMenus()
    }
    func textView(_ textView:UITextView,shouldChangeTextIn range:NSRange,replacementText text:String)->Bool {
        if let ink = insertionStyle { textView.typingAttributes = ink.attrs; expectedCaret = range.location + text.utf16.count }
        return true
    }
    func textViewDidChange(_ textView:UITextView){dirty = true; hint.isHidden = !textView.text.isEmpty; if !changing {refreshTypedEffect(); updateMenus()}}
    func textViewDidChangeSelection(_ textView:UITextView){
        guard !changing else {return}
        let range = textView.selectedRange
        if let ink = insertionStyle {
            if range.length == 0 && (range == insertionAt || range.location == expectedCaret) {
                insertionAt = range; expectedCaret = nil; textView.typingAttributes = ink.attrs
            } else { insertionStyle = nil; insertionAt = nil; expectedCaret = nil }
        }
        updateMenus()
    }
    private func refreshTypedEffect(){
        guard body.markedTextRange == nil, body.selectedRange.location > 0 else { return }
        let storage = body.textStorage, index = min(body.selectedRange.location, storage.length) - 1
        guard index >= 0 else { return }
        let attrs = storage.attributes(at:index,effectiveRange:nil)
        let ink = Ink(attrs:attrs)
        guard ink.finish != .plain, attrs[.attachment] == nil else { return }
        changing = true
        RichText.style(ink,on:storage,range:(storage.string as NSString).rangeOfComposedCharacterSequence(at:index))
        changing = false
    }
    private func refreshPhotosMenu(){
        guard song.kind == .moment else { return }
        var actions: [UIMenuElement] = [UIAction(title:"Добавить фото из «Файлов»",image:UIImage(systemName:"photo.badge.plus")){[weak self] _ in self?.pickPhoto()}]
        let storage = body.textStorage
        var items: [UIMenuElement] = []
        storage.enumerateAttribute(.attachment,in:NSRange(location:0,length:storage.length)){ value, range, _ in
            guard let item = value as? JournalAttachment else { return }
            let number = items.count + 1
            items.append(UIAction(title:"Фото \(number)"){[weak self] _ in self?.adjustPhoto(item,range) })
        }
        if !items.isEmpty { actions.append(UIMenu(title:"Положение фото",children:items)) }
        photosButton.menu = UIMenu(title:"Фото момента",children:actions)
    }
    private func pickPhoto(){
        guard song.kind == .moment else { return }
        importPosition = min(body.selectedRange.location, body.textStorage.length)
        body.resignFirstResponder()
        let picker = UIDocumentPickerViewController(forOpeningContentTypes:[.image], asCopy:true)
        picker.delegate = self; present(picker,animated:true)
    }
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]){
        guard song.kind == .moment, let url = urls.first else { return }
        guard !importingPhoto else { return }
        let position = importPosition
        importingPhoto = true; photosButton.isEnabled = false; saveItem.isEnabled = false
        body.isEditable = false
        photoSpinner.accessibilityLabel = "Добавляем фото"; photoSpinner.startAnimating()
        let previousTitle = navigationItem.titleView; navigationItem.titleView = photoSpinner
        UIAccessibility.post(notification:.announcement,argument:"Добавляем фото")
        DispatchQueue.global(qos:.userInitiated).async {
            let result = Result { try JournalPhotos.importFile(url) }
            DispatchQueue.main.async { [weak self] in
                guard let self = self, self.viewIfLoaded?.window != nil else {
                    if case .success(let id) = result { JournalPhotos.discard([id],keeping:[]) }
                    return
                }
                self.importingPhoto = false; self.photosButton.isEnabled = true; self.saveItem.isEnabled = true
                self.body.isEditable = true; self.photoSpinner.stopAnimating(); self.navigationItem.titleView = previousTitle
                switch result {
                case .success(let id): self.insertPhoto(id,at:position)
                case .failure(let error): self.problem(error)
                }
            }
        }
    }
    private func insertPhoto(_ id:UUID,at position:Int){
        draftPhotos.insert(id)
        let storage = body.textStorage, index = min(position,body.textStorage.length)
        let attachment = JournalAttachment(PhotoPlacement(id:id,location:index,scale:0.78,rotation:0))
        let block = NSMutableAttributedString(string:"\n",attributes:Ink().attrs)
        block.append(NSAttributedString(attachment:attachment))
        block.append(NSAttributedString(string:"\n",attributes:Ink().attrs))
        changing = true
        storage.insert(block,at:index); body.selectedRange = NSRange(location:index+block.length,length:0)
        changing = false; textViewDidChange(body)
    }
    private func adjustPhoto(_ photo: JournalAttachment, _ range: NSRange){
        guard !importingPhoto else { return }
        body.resignFirstResponder()
        let current: (NSTextStorage) -> Bool = { storage in
            range.location < storage.length && NSMaxRange(range) <= storage.length &&
            (storage.attribute(.attachment,at:range.location,effectiveRange:nil) as? JournalAttachment) === photo
        }
        let screen = PhotoInspector(photo:photo.placement,done:{[weak self] scale,rotation in
            guard let self = self, current(self.body.textStorage) else { return }
            let placement = PhotoPlacement(id:photo.placement.id,location:range.location,scale:scale,rotation:rotation)
            self.body.textStorage.addAttribute(.attachment,value:JournalAttachment(placement),range:range)
            self.dirty = true; self.updateMenus()
        },remove:{[weak self] in
            guard let self = self, current(self.body.textStorage) else { return }
            self.body.textStorage.deleteCharacters(in:range); self.textViewDidChange(self.body)
        })
        let navigation = UINavigationController(rootViewController:screen)
        navigation.modalPresentationStyle = .pageSheet
        navigation.sheetPresentationController?.detents = [.large()]
        navigation.sheetPresentationController?.prefersGrabberVisible = true
        Night.navigation(navigation); present(navigation,animated:true)
    }
    @objc private func dismissKeyboard(){body.resignFirstResponder()}
    @objc private func save(){
        do {try book.save(id:song.id,lyrics:RichText.capture(body.attributedText,allowPhotos:song.kind == .moment)); JournalPhotos.discard(draftPhotos.union(song.lyrics.photos.map(\.id)),keeping:book.referencedPhotoIDs); draftPhotos.removeAll(); dirty = false; view.endEditing(true); navigationController?.popToRootViewController(animated:true)}
        catch{problem(error)}
    }
    @objc private func leave(){
        guard dirty else {navigationController?.popViewController(animated:true); return}
        let a = UIAlertController(title:"Выйти без сохранения?",message:nil,preferredStyle:.alert)
        a.addAction(UIAlertAction(title:"Продолжить писать",style:.cancel))
        a.addAction(UIAlertAction(title:"Выйти",style:.destructive){[weak self] _ in if let self = self { JournalPhotos.discard(self.draftPhotos,keeping:self.book.referencedPhotoIDs); self.navigationController?.popViewController(animated:true) }})
        present(a,animated:true)
    }
}