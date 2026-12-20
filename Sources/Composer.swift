import UIKit

final class Composer:UIViewController,UITextFieldDelegate {
    var onCreate:((String,ManualDate,SongKind,Face)throws->Void)?
    private var kind:SongKind?
    private var face=Face.manrope
    private let titleField=UITextField(),dateField=UITextField()
    private let shell=UIView(), scroll=UIScrollView(), stack=UIStackView()
    private let chooser=UIStackView(), form=UIStackView()
    private let heading=Night.label(24,.semibold), caption=Night.label(14,.regular,Night.muted)
    private let typeLine=UIButton(type:.system),fontLine=UIButton(type:.system),done=UIButton(type:.system)
    private let warning=Night.label(13,.medium,UIColor(rgb:0xFFB4C0))
    private let titleLabel=Night.label(14,.medium),dateLabel=Night.label(14,.medium)
    override func viewDidLoad(){
        super.viewDidLoad()
        view.backgroundColor=UIColor(rgb:0x091323).withAlphaComponent(0.65)
        view.tintColor=Night.teal; view.accessibilityViewIsModal=true
        let close=UIButton(type:.system); close.setImage(UIImage(systemName:"xmark",withConfiguration:UIImage.SymbolConfiguration(pointSize:13,weight:.semibold)),for:.normal)
        close.accessibilityLabel="Закрыть создание"; close.addTarget(self,action:#selector(cancel),for:.touchUpInside)
        close.widthAnchor.constraint(equalToConstant:44).isActive=true; close.heightAnchor.constraint(equalToConstant:44).isActive=true
        let top=UIStackView(arrangedSubviews:[heading,close]); top.alignment = .center; top.spacing = 4
        heading.text="Новая запись"; heading.numberOfLines=0; heading.accessibilityTraits.insert(.header)
        caption.text="Выбери, что хочешь сохранить."; caption.numberOfLines=0
        stack.axis = .vertical; stack.alignment = .fill; stack.spacing=12
        [top,caption,chooser,form].forEach{stack.addArrangedSubview($0)}
        stack.setCustomSpacing(5,after:top); stack.setCustomSpacing(17,after:caption)
        chooser.axis = .vertical; chooser.spacing=9
        chooser.addArrangedSubview(kindButton(.song,"music.note"))
        chooser.addArrangedSubview(kindButton(.moment,"photo.on.rectangle"))
        form.axis = .vertical; form.spacing = 8; form.isHidden=true
        typeLine.contentHorizontalAlignment = .leading
        typeLine.titleLabel?.font = .systemFont(ofSize:13,weight:.semibold)
        typeLine.setTitle("‹  Тип записи",for:.normal); typeLine.addTarget(self,action:#selector(backToType),for:.touchUpInside)
        applySoft(typeLine.heightAnchor.constraint(greaterThanOrEqualToConstant:44))
        configureField(titleField,placeholder:"Например, «Синий час»",label:"Название")
        configureField(dateField,placeholder:"ДД.ММ.ГГГГ",label:"Дата: день, месяц, год")
        titleField.returnKeyType = .next; dateField.returnKeyType = .done
        dateField.keyboardType = .numbersAndPunctuation
        form.setCustomSpacing(4,after:typeLine)
        let fontCaption=Night.label(14,.medium); fontCaption.text="Шрифт названия"
        fontLine.contentHorizontalAlignment = .trailing; fontLine.titleLabel?.font = .systemFont(ofSize:14,weight:.semibold)
        fontLine.showsMenuAsPrimaryAction=true; fontLine.accessibilityLabel="Шрифт названия"
        applySoft(fontLine.heightAnchor.constraint(greaterThanOrEqualToConstant:44))
        let fontRow=UIStackView(arrangedSubviews:[fontCaption,fontLine]); fontRow.alignment = .center; fontRow.distribution = .fill; fontRow.spacing=8
        fontLine.setContentCompressionResistancePriority(.defaultLow,for:.horizontal)
        fontLine.titleLabel?.lineBreakMode = .byTruncatingTail
        warning.text="Проверь дату: ДД.ММ.ГГГГ"; warning.numberOfLines=0; warning.isHidden=true
        var send=UIButton.Configuration.filled(); send.title="Создать"; send.baseBackgroundColor=Night.teal; send.baseForegroundColor=Night.base; send.cornerStyle = .medium
        send.contentInsets=NSDirectionalEdgeInsets(top:12,leading:12,bottom:12,trailing:12)
        done.configuration=send; done.addTarget(self,action:#selector(save),for:.touchUpInside)
        applySoft(done.heightAnchor.constraint(greaterThanOrEqualToConstant:46))
        [typeLine,titleLabel,titleField,dateLabel,dateField,warning,fontRow,done].forEach{form.addArrangedSubview($0)}
        form.setCustomSpacing(12,after:titleField); form.setCustomSpacing(8,after:fontRow)
        setFont(.manrope)

        Night.panelize(shell,radius:28,opacity:1)
        shell.layer.shadowColor=UIColor.black.cgColor; shell.layer.shadowOpacity=0.36; shell.layer.shadowRadius=26; shell.layer.shadowOffset=CGSize(width:0,height:12)
        shell.translatesAutoresizingMaskIntoConstraints=false; scroll.translatesAutoresizingMaskIntoConstraints=false; stack.translatesAutoresizingMaskIntoConstraints=false
        scroll.layer.cornerRadius=28; scroll.layer.cornerCurve = .continuous; scroll.alwaysBounceVertical=false; scroll.keyboardDismissMode = .interactive; scroll.showsVerticalScrollIndicator=false
        view.addSubview(shell); shell.addSubview(scroll); scroll.addSubview(stack)
        let available=UILayoutGuide(); view.addLayoutGuide(available)
        let preferredWidth=shell.widthAnchor.constraint(equalTo:view.safeAreaLayoutGuide.widthAnchor,constant:-42); preferredWidth.priority=UILayoutPriority(820)
        let fitHeight=scroll.heightAnchor.constraint(equalTo:scroll.contentLayoutGuide.heightAnchor); fitHeight.priority=UILayoutPriority(790)
        NSLayoutConstraint.activate([
            available.topAnchor.constraint(equalTo:view.safeAreaLayoutGuide.topAnchor,constant:12),
            available.bottomAnchor.constraint(equalTo:view.keyboardLayoutGuide.topAnchor,constant:-12),
            available.leadingAnchor.constraint(equalTo:view.safeAreaLayoutGuide.leadingAnchor),
            available.trailingAnchor.constraint(equalTo:view.safeAreaLayoutGuide.trailingAnchor),
            preferredWidth,shell.widthAnchor.constraint(lessThanOrEqualToConstant:354),
            shell.centerXAnchor.constraint(equalTo:available.centerXAnchor),shell.centerYAnchor.constraint(equalTo:available.centerYAnchor),
            shell.topAnchor.constraint(greaterThanOrEqualTo:available.topAnchor),shell.bottomAnchor.constraint(lessThanOrEqualTo:available.bottomAnchor),
            scroll.topAnchor.constraint(equalTo:shell.topAnchor),scroll.bottomAnchor.constraint(equalTo:shell.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo:shell.leadingAnchor),scroll.trailingAnchor.constraint(equalTo:shell.trailingAnchor),fitHeight,
            stack.topAnchor.constraint(equalTo:scroll.contentLayoutGuide.topAnchor,constant:14),
            stack.bottomAnchor.constraint(equalTo:scroll.contentLayoutGuide.bottomAnchor,constant:-20),
            stack.leadingAnchor.constraint(equalTo:scroll.contentLayoutGuide.leadingAnchor,constant:18),
            stack.trailingAnchor.constraint(equalTo:scroll.contentLayoutGuide.trailingAnchor,constant:-18),
            stack.widthAnchor.constraint(equalTo:scroll.frameLayoutGuide.widthAnchor,constant:-36)
        ])
    }
    private func kindButton(_ choice:SongKind,_ icon:String)->UIButton{
        let button=UIButton(type:.system)
        var s=UIButton.Configuration.tinted(); s.title=choice.title
        s.image=UIImage(systemName:icon,withConfiguration:UIImage.SymbolConfiguration(pointSize:17,weight:.medium))
        s.imagePadding=10; s.baseForegroundColor=Night.teal; s.baseBackgroundColor=Night.line
        s.cornerStyle = .medium; s.contentInsets=NSDirectionalEdgeInsets(top:12,leading:13,bottom:12,trailing:13)
        button.contentHorizontalAlignment = .leading; button.configuration=s
        applySoft(button.heightAnchor.constraint(greaterThanOrEqualToConstant:48))
        button.addAction(UIAction{[weak self] _ in self?.showForm(choice)},for:.touchUpInside)
        return button
    }
    private func configureField(_ field:UITextField,placeholder:String,label:String){
        field.attributedPlaceholder=NSAttributedString(string:placeholder,attributes:[.foregroundColor:Night.muted.withAlphaComponent(0.76)])
        field.accessibilityLabel=label; field.font = .preferredFont(forTextStyle:.body); field.adjustsFontForContentSizeCategory=true
        field.textColor=Night.white; field.tintColor=Night.teal; field.delegate=self
        field.keyboardAppearance = .dark; field.autocapitalizationType = .none; field.autocorrectionType = .no
        field.spellCheckingType = .no; field.smartDashesType = .no; field.smartQuotesType = .no; field.smartInsertDeleteType = .no
        if #available(iOS 17.0,*){field.inlinePredictionType = .no}
        field.leftView=UIView(frame:CGRect(x:0,y:0,width:11,height:1)); field.leftViewMode = .always
        field.rightView=UIView(frame:CGRect(x:0,y:0,width:11,height:1)); field.rightViewMode = .always
        Night.panelize(field,radius:10); field.backgroundColor=Night.base.withAlphaComponent(0.65)
        applySoft(field.heightAnchor.constraint(greaterThanOrEqualToConstant:46))
        field.addTarget(self,action:#selector(fieldsChanged),for:.editingChanged)
    }
    private func showForm(_ choice:SongKind){
        kind=choice; heading.text=choice == .song ? "Новая песня" : "Новый момент"
        titleLabel.text=choice == .song ? "Название песни" : "Название момента"
        titleField.accessibilityLabel=titleLabel.text
        dateLabel.text=choice == .song ? "Когда была сделана" : "Дата момента"
        caption.isHidden=true; chooser.isHidden=true; form.isHidden=false; fieldsChanged()
        UIAccessibility.post(notification:.layoutChanged,argument:heading)
    }
    @objc private func backToType(){
        view.endEditing(true); kind=nil
        heading.text="Новая запись"; caption.isHidden=false; chooser.isHidden=false; form.isHidden=true
        UIAccessibility.post(notification:.layoutChanged,argument:heading)
    }
    private func setFont(_ value:Face){
        face=value; titleField.font=value.font(.text,size:17)
        fontLine.setTitle(value.title+"  ▾",for:.normal); fontLine.accessibilityValue=value.title
        func row(_ face:Face)->UIAction{UIAction(title:face.title,state:face==value ? .on:.off){[weak self] _ in self?.setFont(face)}}
        var choices:[UIMenuElement]=Face.allBundled.map{row($0)}
        let own=FontShelf.shared.fonts.map{row(.imported($0.id))}
        if !own.isEmpty{choices.append(UIMenu(title:"Свои шрифты",children:own))}
        fontLine.menu=UIMenu(title:"Шрифт названия",children:choices)
    }
    @objc private func fieldsChanged(){
        let text=dateField.text ?? "", date=ManualDate(text)
        let title=(titleField.text ?? "").trimmingCharacters(in:.whitespacesAndNewlines)
        warning.isHidden=text.count<10 || date != nil
        done.isEnabled = !title.isEmpty && date != nil
    }
    func textFieldShouldReturn(_ textField:UITextField)->Bool {
        if textField === titleField {dateField.becomeFirstResponder()}
        else {dateField.resignFirstResponder(); fieldsChanged()}
        return true
    }
    @objc private func cancel(){dismiss(animated:true)}
    @objc private func save(){
        guard let kind=kind,let date=ManualDate(dateField.text ?? "") else{return}
        do{try onCreate?(titleField.text ?? "",date,kind,face); view.endEditing(true); dismiss(animated:true)}
        catch{problem(error)}
    }
}
