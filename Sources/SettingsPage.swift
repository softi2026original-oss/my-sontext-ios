import UIKit
import UniformTypeIdentifiers

final class SettingsPage:UIViewController,UIDocumentPickerDelegate {
    private let preferences = Preferences.shared, shelf = FontShelf.shared
    private let theme = UIButton(type:.system), accent = UIButton(type:.system), addFont = UIButton(type:.system)
    private let brightness = UISlider(), volume = UISlider(), bValue = Night.label(14,.medium,Night.muted), vValue = Night.label(14,.medium,Night.muted)
    private let season = UISegmentedControl(items:["Зима","Лето"])
    private let snow = UISwitch(), preview = UIImageView()
    private let backdrop = UIButton(type:.system), reset = UIButton(type:.system)
    private var choosingBackdrop = false
    private let fontRows = UIStackView()
    private var panels:[UIView] = [], busy = false
    override func viewDidLoad(){
        super.viewDidLoad(); sky(); title = "Настройки"; navigationItem.backButtonTitle = "Назад"
        let scroll = UIScrollView(); scroll.alwaysBounceVertical = true
        let stack = UIStackView(); stack.axis = .vertical; stack.spacing = 14
        scroll.translatesAutoresizingMaskIntoConstraints = false; stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll); scroll.addSubview(stack)
        let g = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([scroll.topAnchor.constraint(equalTo:g.topAnchor),scroll.bottomAnchor.constraint(equalTo:g.bottomAnchor),scroll.leadingAnchor.constraint(equalTo:g.leadingAnchor),scroll.trailingAnchor.constraint(equalTo:g.trailingAnchor),
            stack.topAnchor.constraint(equalTo:scroll.contentLayoutGuide.topAnchor,constant:12),stack.bottomAnchor.constraint(equalTo:scroll.contentLayoutGuide.bottomAnchor,constant:-20),stack.leadingAnchor.constraint(equalTo:scroll.contentLayoutGuide.leadingAnchor,constant:18),stack.trailingAnchor.constraint(equalTo:scroll.contentLayoutGuide.trailingAnchor,constant:-18),stack.widthAnchor.constraint(equalTo:scroll.frameLayoutGuide.widthAnchor,constant:-36)])
        makeSelection(theme,"Тема"); makeSelection(accent,"Акцент")
        brightness.minimumValue = 0.35; brightness.maximumValue = 1; brightness.accessibilityLabel = "Яркость приложения"
        volume.minimumValue = 0; volume.maximumValue = 1; volume.accessibilityLabel = "Громкость музыки"
        brightness.addTarget(self,action:#selector(brightnessChanged),for:.valueChanged)
        volume.addTarget(self,action:#selector(volumeChanged),for:.valueChanged)
        season.selectedSegmentIndex = preferences.value.theme.isWinter ? 0 : 1
        season.accessibilityLabel = "Группа тем"
        season.addTarget(self,action:#selector(seasonChanged),for:.valueChanged)
        snow.accessibilityLabel = "Снегопад"
        snow.setContentHuggingPriority(.required,for:.horizontal)
        snow.addTarget(self,action:#selector(snowChanged),for:.valueChanged)
        preview.contentMode = .scaleAspectFill; preview.clipsToBounds = true
        preview.layer.cornerRadius = 12; preview.layer.cornerCurve = .continuous
        applySoft(preview.heightAnchor.constraint(equalToConstant:94))
        preview.isAccessibilityElement = true; preview.accessibilityLabel = "Предпросмотр своего фона"
        setupButton(backdrop,title:"Выбрать фон",symbol:"photo",action:#selector(pickBackdrop))
        setupButton(reset,title:"Вернуть фон темы",symbol:"arrow.uturn.backward",action:#selector(resetBackdrop))
        let visual = section("Оформление",icon:"moon.stars",contents:[season,row(NightText("Тема"),theme),row(NightText("Акцент"),accent),row(NightText("Снегопад зимой"),snow),slide("Яркость приложения",bValue,brightness)])
        let wall = section("Задний фон",icon:"photo.on.rectangle",contents:[preview,backdrop,reset])
        let sound = section("Музыка",icon:"speaker.wave.2",contents:[slide("Громкость плеера",vValue,volume)])
        addFont.setTitle("Добавить шрифт",for:.normal); addFont.setImage(UIImage(systemName:"plus"),for:.normal)
        addFont.titleLabel?.font = .systemFont(ofSize:16,weight:.semibold); addFont.contentHorizontalAlignment = .leading
        addFont.addTarget(self,action:#selector(pick),for:.touchUpInside); addFont.heightAnchor.constraint(greaterThanOrEqualToConstant:44).isActive = true
        fontRows.axis = .vertical; fontRows.spacing = 8
        let hint = Night.label(13,.regular,Night.muted); hint.numberOfLines = 0; hint.text = "TTF или OTF из «Файлов». Шрифты хранятся на iPhone и доступны в редакторе."
        let fonts = section("Свои шрифты",icon:"textformat",contents:[hint,addFont,fontRows])
        [visual,wall,sound,fonts].forEach { stack.addArrangedSubview($0) }
        apply(); showFonts()
    }
    private func NightText(_ label:String)->UILabel { let l = Night.label(15,.medium); l.text = label; l.numberOfLines = 0; return l }
    private func makeSelection(_ button:UIButton,_ label:String){
        button.accessibilityLabel = label; button.showsMenuAsPrimaryAction = true
        button.titleLabel?.font = .systemFont(ofSize:15,weight:.semibold)
        button.contentHorizontalAlignment = .trailing; button.setContentHuggingPriority(.required,for:.horizontal)
        button.heightAnchor.constraint(greaterThanOrEqualToConstant:44).isActive = true
    }
    private func row(_ label:UIView,_ item:UIView)->UIStackView {
        let s = UIStackView(arrangedSubviews:[label,item]); s.axis = .horizontal; s.alignment = .center; s.spacing = 9; return s
    }
    private func slide(_ title:String,_ value:UILabel,_ slider:UISlider)->UIStackView{
        value.textAlignment = .right; value.setContentHuggingPriority(.required,for:.horizontal); value.isAccessibilityElement = false
        let s = UIStackView(arrangedSubviews:[row(NightText(title),value),slider]); s.axis = .vertical; s.spacing = 1; return s
    }
    private func section(_ title:String,icon:String,contents:[UIView])->UIView{
        let icon = UIImageView(image:UIImage(systemName:icon)); icon.contentMode = .scaleAspectFit
        icon.tintColor = Night.muted; icon.widthAnchor.constraint(equalToConstant:20).isActive = true
        let h = Night.label(18,.semibold); h.text = title; h.accessibilityTraits.insert(.header)
        let horizontal = UIStackView(arrangedSubviews:[icon,h]); horizontal.spacing = 10; horizontal.alignment = .center
        let all = UIStackView(arrangedSubviews:[horizontal]+contents); all.axis = .vertical; all.spacing = 9; all.translatesAutoresizingMaskIntoConstraints = false
        let box = UIView(); Night.panelize(box); box.addSubview(all); panels.append(box)
        NSLayoutConstraint.activate([all.leadingAnchor.constraint(equalTo:box.leadingAnchor,constant:15),all.trailingAnchor.constraint(equalTo:box.trailingAnchor,constant:-15),all.topAnchor.constraint(equalTo:box.topAnchor,constant:15),all.bottomAnchor.constraint(equalTo:box.bottomAnchor,constant:-15)])
        return box
    }
    private func apply(){
        sky(); Night.navigation(navigationController); panels.forEach { Night.panelize($0) }
        let v = preferences.value
        theme.tintColor = Night.teal; accent.tintColor = Night.teal; addFont.tintColor = Night.teal
        theme.setTitle(v.theme.title+"  ▾",for:.normal); theme.accessibilityValue = v.theme.title
        accent.setTitle(v.accent.title+"  ▾",for:.normal); accent.accessibilityValue = v.accent.title
        theme.setImage(Night.swatch(v.theme),for:.normal)
        updateThemeMenu()
        snow.isOn = v.snowEnabled; snow.onTintColor = Night.teal.withAlphaComponent(0.65)
        season.selectedSegmentTintColor = Night.teal.withAlphaComponent(0.34)
        preview.image = v.backgroundID.flatMap{BackdropFiles.image($0)}
        preview.isHidden = preview.image == nil
        reset.isHidden = v.backgroundID == nil
        backdrop.tintColor = Night.teal; reset.tintColor = Night.muted
        backdrop.isEnabled = !busy; reset.isEnabled = !busy
        accent.menu = UIMenu(title:"Цвет акцента",children:AccentChoice.allCases.map { opt in
            UIAction(title:opt.title,state:opt == v.accent ? .on : .off){[weak self] _ in self?.preferences.update{$0.accent = opt}; self?.apply()}
        })
        brightness.minimumTrackTintColor = Night.teal; volume.minimumTrackTintColor = Night.teal
        brightness.maximumTrackTintColor = Night.line; volume.maximumTrackTintColor = Night.line
        brightness.value = Float(v.luminance); volume.value = Float(v.volume); updateReadouts()
    }
    private func setupButton(_ button:UIButton,title:String,symbol:String,action:Selector){
        var style = UIButton.Configuration.plain()
        style.title = title; style.image = UIImage(systemName:symbol); style.imagePadding = 9
        style.contentInsets = NSDirectionalEdgeInsets(top:7,leading:0,bottom:7,trailing:0)
        button.configuration = style; button.contentHorizontalAlignment = .leading
        button.heightAnchor.constraint(greaterThanOrEqualToConstant:44).isActive = true
        button.addTarget(self,action:action,for:.touchUpInside)
    }
    private func updateThemeMenu(){
        let selected = preferences.value.theme, winter = season.selectedSegmentIndex == 0
        theme.menu = UIMenu(title:winter ? "Зимние темы" : "Летние темы",children:ThemeChoice.allCases.filter{$0.isWinter == winter}.map{ opt in
            UIAction(title:opt.title,image:Night.swatch(opt),state:opt == selected ? .on : .off){[weak self] _ in
                self?.preferences.update{$0.theme = opt}; self?.apply()
            }
        })
    }
    @objc private func seasonChanged(){
        let winter = season.selectedSegmentIndex == 0
        if let first = ThemeChoice.allCases.first(where:{$0.isWinter == winter}), preferences.value.theme.isWinter != winter {
            preferences.update{$0.theme = first}
        }
        apply()
    }
    @objc private func snowChanged(){
        preferences.update{$0.snowEnabled = snow.isOn}
        apply()
    }
    @objc private func pickBackdrop(){
        guard !busy else{return}
        choosingBackdrop = true
        let picker = UIDocumentPickerViewController(forOpeningContentTypes:[.image],asCopy:true)
        picker.delegate = self; present(picker,animated:true)
    }
    @objc private func resetBackdrop(){
        guard !busy,let old = preferences.value.backgroundID else{return}
        preferences.update{$0.backgroundID = nil}
        if preferences.value.backgroundID == nil {BackdropFiles.discard(old)}
        apply()
    }
    private func installBackdrop(_ url:URL){
        busy = true; apply()
        DispatchQueue.global(qos:.userInitiated).async {
            let result = Result{try BackdropFiles.install(url)}
            DispatchQueue.main.async{[weak self] in
                guard let self = self else {
                    if case .success(let id) = result {BackdropFiles.discard(id)}
                    return
                }
                self.busy = false
                switch result {
                case .success(let id):
                    let old = self.preferences.value.backgroundID
                    self.preferences.update{$0.backgroundID = id}
                    if self.preferences.value.backgroundID == id {BackdropFiles.discard(old)}
                    else {BackdropFiles.discard(id)}
                case .failure(let error):
                    self.problem(error,title:"Не удалось выбрать фон")
                }
                self.apply()
            }
        }
    }
    private func updateReadouts(){
        bValue.text = "\(Int((preferences.value.luminance*100).rounded()))%"
        vValue.text = "\(Int((preferences.value.volume*100).rounded()))%"
        brightness.accessibilityValue = bValue.text; volume.accessibilityValue = vValue.text
    }
    @objc private func brightnessChanged(){
        preferences.update{$0.brightness(Double(brightness.value))}
        sky(); Night.navigation(navigationController); panels.forEach { Night.panelize($0) }; updateReadouts()
    }
    @objc private func volumeChanged(){ preferences.update{$0.playerVolume(Double(volume.value))}; updateReadouts() }
    private func showFonts(){
        for sub in fontRows.arrangedSubviews { fontRows.removeArrangedSubview(sub); sub.removeFromSuperview() }
        func add(_ text:String,_ size:CGFloat,_ color:UIColor){
            let label = Night.label(size,.regular,color); label.text = text; label.numberOfLines = 0; fontRows.addArrangedSubview(label)
        }
        if shelf.fonts.isEmpty { add("Пока нет добавленных шрифтов.",13,Night.muted) }
        for font in shelf.fonts {
            add(font.title + (font.russian ? "" : " · неполная кириллица"),14,Night.white)
        }
        if shelf.hasUnavailable { add("Некоторые ранее сохранённые шрифты недоступны.",13,Night.muted) }
    }
    @objc private func pick(){
        guard !busy else {return}
        choosingBackdrop = false
        let picker = UIDocumentPickerViewController(forOpeningContentTypes:FontShelf.pickerTypes,asCopy:true)
        picker.allowsMultipleSelection = true; picker.delegate = self; present(picker,animated:true)
    }
    func documentPicker(_ controller:UIDocumentPickerViewController,didPickDocumentsAt urls:[URL]){
        guard let first = urls.first else {return}
        if choosingBackdrop {choosingBackdrop = false; installBackdrop(first); return}
        busy = true; apply(); addFont.isEnabled = false; addFont.setTitle("Добавляем…",for:.normal)
        DispatchQueue.global(qos:.userInitiated).async {
            let jobs = urls.map{ url in Result { try FontShelf.stage(url) } }
            DispatchQueue.main.async { [weak self] in
                var failures:[String] = []; var success = 0
                for (n,item) in jobs.enumerated(){
                    do { let pair = try item.get(); try FontShelf.shared.retain(pair.0,pair.1); success += 1 }
                    catch {failures.append(urls[n].lastPathComponent + ": " + error.localizedDescription)}
                }
                self?.busy = false; self?.addFont.isEnabled = true; self?.addFont.setTitle("Добавить шрифт",for:.normal)
                self?.apply(); self?.showFonts(); self?.importReport(failures,successes:success)
            }
        }
    }
}
