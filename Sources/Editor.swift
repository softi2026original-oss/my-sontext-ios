import UIKit

private func paper(_ v:UITextView){
    v.backgroundColor = .clear; v.textColor = Night.white; v.tintColor = Night.teal
    v.textContainerInset = UIEdgeInsets(top:10,left:16,bottom:28,right:16)
    v.font = Face.manrope.font(.text); v.alwaysBounceVertical = true; v.adjustsFontForContentSizeCategory = true
}
private func titleLabel(_ name:String)->UILabel {
    let l = Night.label(29,.bold); l.text = name; l.numberOfLines = 2; l.accessibilityTraits.insert(.header); return l
}
final class Reader:UIViewController {
    private let book:Notebook,id:UUID
    init(_ book:Notebook,_ id:UUID){self.book = book; self.id = id; super.init(nibName:nil,bundle:nil)}
    required init?(coder:NSCoder){fatalError()}
    override func viewDidLoad(){
        super.viewDidLoad(); sky(); title = "Текст"
        guard let song = book.songs.first(where:{$0.id == id}) else{return}
        let pencil = UIBarButtonItem(image:UIImage(systemName:"pencil"),style:.plain,target:self,action:#selector(edit))
        pencil.accessibilityLabel = "Редактировать текст"; navigationItem.rightBarButtonItem = pencil
        let head = titleLabel(song.name),stamp = Night.label(13,.regular,Night.muted),body = UITextView()
        stamp.text = Night.day.string(from:song.composed)
        paper(body); body.isEditable = false; body.isSelectable = true; body.accessibilityLabel = "Текст песни"; body.attributedText = RichText.render(song.lyrics)
        [head,stamp,body].forEach{view.addSubview($0); $0.translatesAutoresizingMaskIntoConstraints = false}
        let g = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([head.topAnchor.constraint(equalTo:g.topAnchor,constant:20),head.leadingAnchor.constraint(equalTo:g.leadingAnchor,constant:20),head.trailingAnchor.constraint(equalTo:g.trailingAnchor,constant:-20),stamp.leadingAnchor.constraint(equalTo:head.leadingAnchor),stamp.topAnchor.constraint(equalTo:head.bottomAnchor,constant:6),body.topAnchor.constraint(equalTo:stamp.bottomAnchor,constant:13),body.leadingAnchor.constraint(equalTo:g.leadingAnchor),body.trailingAnchor.constraint(equalTo:g.trailingAnchor),body.bottomAnchor.constraint(equalTo:g.bottomAnchor)])
    }
    @objc private func edit(){if let song = book.songs.first(where:{$0.id == id}){navigationController?.pushViewController(Editor(book,song),animated:true)}}
}
final class PlainPasteText:UITextView {
    override func paste(_ sender:Any?){if let plain = UIPasteboard.general.string { insertText(plain) }}
}
final class Editor:UIViewController,UITextViewDelegate{
    private let book:Notebook,song:Song,body = PlainPasteText(),hint = Night.label(17,.regular,Night.muted)
    private let faceButton = UIButton(type:.system),hueButton = UIButton(type:.system),levelButton = UIButton(type:.system)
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
        let head = titleLabel(song.name)
        paper(body); body.accessibilityLabel = "Текст песни"; body.allowsEditingTextAttributes = false
        body.autocapitalizationType = .sentences; body.keyboardDismissMode = .interactive
        body.attributedText = RichText.render(song.lyrics); body.typingAttributes = Ink().attrs; body.delegate = self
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
        var faces:[UIMenuElement] = Face.bundled.map { fontAction($0) }
        let custom = FontShelf.shared.fonts.map{fontAction(.imported($0.id))}
        if !custom.isEmpty {faces.append(UIMenu(title:"Свои шрифты",image:UIImage(systemName:"textformat"),children:custom))}
        faceButton.menu = UIMenu(title:"Шрифт",children:faces)
        hueButton.menu = UIMenu(title:"Цвет текста",children:Hue.allCases.map { hue in
            UIAction(title:hue.title,image:UIImage(systemName:"circle.fill")?.withTintColor(hue.color,renderingMode:.alwaysOriginal),state:ink.hue == hue ? .on : .off){[weak self] _ in self?.apply{$0.hue = hue}}
        })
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
            storage.enumerateAttributes(in:range){attrs,r,_ in var k = Ink(attrs:attrs); transform(&k); edits.append((r,k))}
            storage.beginEditing(); for (r,ink) in edits {storage.addAttributes(ink.attrs,range:r)}; storage.endEditing()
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
    func textViewDidChange(_ textView:UITextView){dirty = true; hint.isHidden = !textView.text.isEmpty; if !changing {updateMenus()}}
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
    @objc private func dismissKeyboard(){body.resignFirstResponder()}
    @objc private func save(){
        do {try book.save(id:song.id,lyrics:RichText.capture(body.attributedText)); dirty = false; view.endEditing(true); navigationController?.popToRootViewController(animated:true)}
        catch{problem(error)}
    }
    @objc private func leave(){
        guard dirty else {navigationController?.popViewController(animated:true); return}
        let a = UIAlertController(title:"Выйти без сохранения?",message:nil,preferredStyle:.alert)
        a.addAction(UIAlertAction(title:"Продолжить писать",style:.cancel))
        a.addAction(UIAlertAction(title:"Выйти",style:.destructive){[weak self] _ in self?.navigationController?.popViewController(animated:true)})
        present(a,animated:true)
    }
}