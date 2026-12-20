import UIKit

@main final class AppDelegate:UIResponder,UIApplicationDelegate {}
final class SceneDelegate:UIResponder,UIWindowSceneDelegate {
    var window:UIWindow?
    func scene(_ scene:UIScene,willConnectTo session:UISceneSession,options connectionOptions:UIScene.ConnectionOptions){
        guard let surface = scene as? UIWindowScene else {return}
        let w = UIWindow(windowScene:surface); window = w; w.overrideUserInterfaceStyle = .dark; w.tintColor = Night.teal
        if DeviceRule.supported(Night.device) {
            let home = Home(Notebook(file:AppFiles.home.appendingPathComponent("songs.json")))
            let nav = UINavigationController(rootViewController:home)
            Night.navigation(nav); w.rootViewController = nav
        } else { w.rootViewController = Unsupported() }
        w.makeKeyAndVisible()
    }
}
final class Unsupported:UIViewController{
    override func viewDidLoad(){
        super.viewDidLoad(); sky()
        let l = Night.label(21,.medium); l.text = "My SonText\n\nЭтот блокнот работает только на iPhone 11 и iPhone 12 Pro."
        l.textAlignment = .center; l.numberOfLines = 0; l.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(l)
        NSLayoutConstraint.activate([l.leadingAnchor.constraint(equalTo:view.layoutMarginsGuide.leadingAnchor,constant:12),l.trailingAnchor.constraint(equalTo:view.layoutMarginsGuide.trailingAnchor,constant:-12),l.centerYAnchor.constraint(equalTo:view.safeAreaLayoutGuide.centerYAnchor)])
    }
}
final class SongCell:UITableViewCell{
    let name = Night.label(18,.semibold), composed = Night.label(13,.regular,Night.muted), edited = Night.label(12,.regular,Night.muted)
    let stack = UIStackView(), icon = UIImageView(), box = UIView()
    override init(style:UITableViewCell.CellStyle,reuseIdentifier:String?){
        super.init(style:style,reuseIdentifier:reuseIdentifier); backgroundColor = .clear; selectionStyle = .none
        Night.panelize(box,radius:16); box.translatesAutoresizingMaskIntoConstraints = false; contentView.addSubview(box)
        stack.axis = .vertical; stack.alignment = .leading; stack.spacing = 4
        name.numberOfLines = 2; composed.numberOfLines = 0; edited.numberOfLines = 0
        [name,composed,edited].forEach{stack.addArrangedSubview($0)}; box.addSubview(stack); stack.translatesAutoresizingMaskIntoConstraints = false
        icon.image = UIImage(systemName:"chevron.right"); icon.contentMode = .scaleAspectFit; box.addSubview(icon); icon.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([box.leadingAnchor.constraint(equalTo:contentView.leadingAnchor,constant:18),box.trailingAnchor.constraint(equalTo:contentView.trailingAnchor,constant:-18),box.topAnchor.constraint(equalTo:contentView.topAnchor,constant:5),box.bottomAnchor.constraint(equalTo:contentView.bottomAnchor,constant:-5),stack.leadingAnchor.constraint(equalTo:box.leadingAnchor,constant:18),stack.trailingAnchor.constraint(equalTo:icon.leadingAnchor,constant:-12),stack.topAnchor.constraint(equalTo:box.topAnchor,constant:15),stack.bottomAnchor.constraint(equalTo:box.bottomAnchor,constant:-15),icon.trailingAnchor.constraint(equalTo:box.trailingAnchor,constant:-16),icon.centerYAnchor.constraint(equalTo:box.centerYAnchor),icon.widthAnchor.constraint(equalToConstant:11),icon.heightAnchor.constraint(equalToConstant:17)])
    }
    required init?(coder:NSCoder){fatalError()}
    func apply(_ song:Song){
        Night.panelize(box,radius:16); icon.tintColor = Night.teal
        name.text = song.name; composed.text = "Создана: " + Night.day.string(from:song.composed)
        edited.text = song.saved ? "Изменено: " + Night.editTime.string(from:song.updated) : "Новый текст"
        accessibilityLabel = [name.text,composed.text,edited.text].compactMap{$0}.joined(separator:", "); accessibilityTraits = [.button]
    }
}
final class Home:UIViewController,UITableViewDataSource,UITableViewDelegate,UISearchBarDelegate {
    private let book:Notebook,table = UITableView(),search = UISearchBar(),empty = Night.label(23,.medium)
    private let tabs = UIStackView(),settings = UIButton(type:.system),music = UIButton(type:.system)
    private var visible:[Song] = [],notified = false
    init(_ book:Notebook){self.book = book;super.init(nibName:nil,bundle:nil)}
    required init?(coder:NSCoder){fatalError()}
    override func viewDidLoad(){
        super.viewDidLoad(); sky(); title = "My SonText"; navigationItem.backButtonTitle = "Назад"
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem:.add,target:self,action:#selector(newSong))
        navigationItem.rightBarButtonItem?.accessibilityLabel = "Добавить песню"
        search.searchBarStyle = .minimal; search.placeholder = "Поиск по названию"; search.delegate = self; search.returnKeyType = .search
        search.searchTextField.autocapitalizationType = .none; search.searchTextField.autocorrectionType = .no
        table.backgroundColor = .clear; table.separatorStyle = .none; table.keyboardDismissMode = .onDrag; table.dataSource = self; table.delegate = self
        table.rowHeight = UITableView.automaticDimension; table.estimatedRowHeight = 98
        table.register(SongCell.self,forCellReuseIdentifier:"song")
        empty.textAlignment = .center; empty.numberOfLines = 0; empty.isUserInteractionEnabled = false
        tabs.axis = .horizontal; tabs.distribution = .fillEqually; tabs.spacing = 1
        tabs.addArrangedSubview(settings); tabs.addArrangedSubview(music)
        settings.addTarget(self,action:#selector(showSettings),for:.touchUpInside); music.addTarget(self,action:#selector(showMusic),for:.touchUpInside)
        for v in [search,table,empty,tabs] as [UIView]{view.addSubview(v); v.translatesAutoresizingMaskIntoConstraints = false}
        let g = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([search.topAnchor.constraint(equalTo:g.topAnchor,constant:4),search.leadingAnchor.constraint(equalTo:g.leadingAnchor,constant:10),search.trailingAnchor.constraint(equalTo:g.trailingAnchor,constant:-10),table.topAnchor.constraint(equalTo:search.bottomAnchor,constant:4),table.leadingAnchor.constraint(equalTo:g.leadingAnchor),table.trailingAnchor.constraint(equalTo:g.trailingAnchor),table.bottomAnchor.constraint(equalTo:tabs.topAnchor,constant:-6),empty.leadingAnchor.constraint(equalTo:g.leadingAnchor,constant:22),empty.trailingAnchor.constraint(equalTo:g.trailingAnchor,constant:-22),empty.centerYAnchor.constraint(equalTo:g.centerYAnchor),tabs.leadingAnchor.constraint(equalTo:g.leadingAnchor,constant:18),tabs.trailingAnchor.constraint(equalTo:g.trailingAnchor,constant:-18),tabs.bottomAnchor.constraint(equalTo:view.keyboardLayoutGuide.topAnchor,constant:-8),tabs.heightAnchor.constraint(greaterThanOrEqualToConstant:55)])
        NotificationCenter.default.addObserver(self,selector:#selector(refreshTabs),name:Music.changed,object:Music.shared)
    }
    override func viewWillAppear(_ animated:Bool){super.viewWillAppear(animated); sky(); Night.navigation(navigationController); search.searchTextField.backgroundColor = Night.panel; refreshTabs(); refresh()}
    override func viewDidAppear(_ animated:Bool){super.viewDidAppear(animated); if book.loadError != nil && !notified {notified = true; problem(NotebookError.blocked,title:"Не удалось открыть тексты")} }
    private func tab(_ b:UIButton,title:String,art:String){
        var c = UIButton.Configuration.plain(); c.title = title; c.baseForegroundColor = Night.teal
        c.image = UIImage(systemName:art,withConfiguration:UIImage.SymbolConfiguration(pointSize:19,weight:.medium))
        c.imagePlacement = .top; c.imagePadding = 3; c.contentInsets = NSDirectionalEdgeInsets(top:6,leading:4,bottom:6,trailing:4)
        c.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var value = incoming; value.font = .systemFont(ofSize:12,weight:.semibold); return value
        }
        b.configuration = c; b.accessibilityLabel = title
    }
    @objc private func refreshTabs(){
        Night.panelize(tabs,radius:18)
        tab(settings,title:"Настройки",art:"gearshape"); tab(music,title:"Музыка",art:Music.shared.playing ? "opticaldisc.fill":"opticaldisc")
        music.accessibilityValue = Music.shared.playing ? "Сейчас играет":nil
    }
    func refresh(){ visible = book.filtered(search.text ?? ""); table.reloadData(); empty.text = book.songs.isEmpty ? "Нету текстов." : "Ничего не найдено."; empty.isHidden = !visible.isEmpty }
    func searchBar(_ searchBar:UISearchBar,textDidChange searchText:String){refresh()}
    func searchBarSearchButtonClicked(_ searchBar:UISearchBar){searchBar.resignFirstResponder()}
    func tableView(_ tableView:UITableView,numberOfRowsInSection section:Int)->Int {visible.count}
    func tableView(_ tableView:UITableView,cellForRowAt path:IndexPath)->UITableViewCell{
        let cell = tableView.dequeueReusableCell(withIdentifier:"song",for:path) as! SongCell; cell.apply(visible[path.row]); return cell
    }
    func tableView(_ tableView:UITableView,didSelectRowAt path:IndexPath){
        search.resignFirstResponder(); let song = visible[path.row]
        let dest:UIViewController = song.saved ? Reader(book,song.id):Editor(book,song)
        navigationController?.pushViewController(dest,animated:true)
    }
    @objc private func showSettings(){search.resignFirstResponder(); navigationController?.pushViewController(SettingsPage(),animated:true)}
    @objc private func showMusic(){search.resignFirstResponder(); navigationController?.pushViewController(MusicPage(),animated:true)}
    @objc private func newSong(){
        search.resignFirstResponder()
        let form = NewSong(); form.onSave = { [weak self] name,date in
            guard let self = self else {return}
            _ = try self.book.create(name:name,composed:date); self.search.text = ""; self.refresh(); self.table.setContentOffset(.zero,animated:false)
        }
        let nav = UINavigationController(rootViewController:form); nav.modalPresentationStyle = .pageSheet; nav.overrideUserInterfaceStyle = .dark; Night.navigation(nav)
        if let sheet = nav.sheetPresentationController {sheet.detents = [.medium(),.large()]; sheet.prefersGrabberVisible = true}
        present(nav,animated:true)
    }
}
final class NewSong:UIViewController,UITextFieldDelegate{
    let name = UITextField(),date = UIDatePicker()
    var onSave:((String,Date)throws->Void)?
    override func viewDidLoad(){
        super.viewDidLoad(); sky(); title = "Новая песня"
        navigationItem.leftBarButtonItem = UIBarButtonItem(title:"Отмена",style:.plain,target:self,action:#selector(close))
        let done = UIBarButtonItem(title:"Создать",style:.done,target:self,action:#selector(create)); done.isEnabled = false; navigationItem.rightBarButtonItem = done
        name.placeholder = "Название песни"; name.accessibilityLabel = "Название песни"; name.returnKeyType = .done; name.autocapitalizationType = .sentences; name.delegate = self; name.textColor = Night.white; name.font = .preferredFont(forTextStyle:.body); name.backgroundColor = Night.panel; name.borderStyle = .roundedRect; name.addTarget(self,action:#selector(changed),for:.editingChanged)
        date.datePickerMode = .date; date.preferredDatePickerStyle = .compact; date.locale = Locale(identifier:"ru_RU"); date.accessibilityLabel = "Когда была сделана"
        let l1 = Night.label(15,.semibold); l1.text = "Название песни"
        let l2 = Night.label(15,.semibold); l2.text = "Когда была сделана"
        let drow = UIStackView(arrangedSubviews:[date,UIView()]); drow.axis = .horizontal
        let box = UIStackView(arrangedSubviews:[l1,name,l2,drow]); box.axis = .vertical; box.spacing = 10; box.setCustomSpacing(22,after:name); box.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(box)
        NSLayoutConstraint.activate([box.topAnchor.constraint(equalTo:view.safeAreaLayoutGuide.topAnchor,constant:22),box.leadingAnchor.constraint(equalTo:view.safeAreaLayoutGuide.leadingAnchor,constant:22),box.trailingAnchor.constraint(equalTo:view.safeAreaLayoutGuide.trailingAnchor,constant:-22),name.heightAnchor.constraint(greaterThanOrEqualToConstant:44)])
    }
    @objc private func changed(){navigationItem.rightBarButtonItem?.isEnabled = !(name.text ?? "").trimmingCharacters(in:.whitespacesAndNewlines).isEmpty}
    @objc private func close(){dismiss(animated:true)}
    @objc private func create(){do{try onSave?(name.text ?? "",date.date); dismiss(animated:true)}catch{problem(error)}}
    func textFieldShouldReturn(_ textField:UITextField)->Bool { name.resignFirstResponder(); return true }
}