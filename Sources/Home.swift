import UIKit
import UniformTypeIdentifiers

@main final class AppDelegate:UIResponder,UIApplicationDelegate {}
final class SceneDelegate:UIResponder,UIWindowSceneDelegate {
    var window:UIWindow?
    func scene(_ scene:UIScene,willConnectTo session:UISceneSession,options connectionOptions:UIScene.ConnectionOptions){
        guard let surface=scene as? UIWindowScene else{return}
        let w=UIWindow(windowScene:surface); window=w; w.overrideUserInterfaceStyle = .dark; w.tintColor=Night.teal
        if DeviceRule.supported(Night.device) {
            let source=AppFiles.home.appendingPathComponent("songs.json")
            let current=AppFiles.home.appendingPathComponent("notebook-v2.json")
            let nav=UINavigationController(rootViewController:Home(Notebook(file:current,legacy:source)))
            Night.navigation(nav); w.rootViewController=nav
        } else {w.rootViewController=Unsupported()}
        w.makeKeyAndVisible()
    }
}
final class Unsupported:UIViewController {
    override func viewDidLoad(){
        super.viewDidLoad(); sky()
        let l=Night.label(21,.medium)
        l.text="My SonText\n\nЭтот блокнот работает только на iPhone 11 и iPhone 12 Pro."
        l.textAlignment = .center; l.numberOfLines=0; l.translatesAutoresizingMaskIntoConstraints=false
        view.addSubview(l)
        NSLayoutConstraint.activate([l.leadingAnchor.constraint(equalTo:view.layoutMarginsGuide.leadingAnchor,constant:12),
            l.trailingAnchor.constraint(equalTo:view.layoutMarginsGuide.trailingAnchor,constant:-12),
            l.centerYAnchor.constraint(equalTo:view.safeAreaLayoutGuide.centerYAnchor)])
    }
}
final class SongCell:UITableViewCell {
    private let name=Night.label(19,.semibold),date=Night.label(13,.medium,Night.muted),edited=Night.label(11,.regular,Night.muted)
    private let box=UIView(), track=UIButton(type:.system), chapter=UIImageView(), arrow=UIImageView()
    private var onToggle:(()->Void)?
    var represented:UUID?
    override init(style:UITableViewCell.CellStyle,reuseIdentifier:String?){
        super.init(style:style,reuseIdentifier:reuseIdentifier)
        backgroundColor = .clear; selectionStyle = .none; contentView.addSubview(box)
        box.translatesAutoresizingMaskIntoConstraints=false; Night.panelize(box,radius:20)
        let badge=UIView(); badge.layer.cornerRadius=15; badge.layer.cornerCurve = .continuous; badge.addSubview(chapter)
        chapter.contentMode = .scaleAspectFit; chapter.translatesAutoresizingMaskIntoConstraints=false
        NSLayoutConstraint.activate([badge.widthAnchor.constraint(equalToConstant:34),badge.heightAnchor.constraint(equalToConstant:34),
            chapter.centerXAnchor.constraint(equalTo:badge.centerXAnchor),chapter.centerYAnchor.constraint(equalTo:badge.centerYAnchor),
            chapter.widthAnchor.constraint(equalToConstant:17),chapter.heightAnchor.constraint(equalToConstant:17)])
        badge.tag=79
        name.numberOfLines=2; name.accessibilityTraits.insert(.header)
        date.numberOfLines=1; edited.numberOfLines=1
        let text=UIStackView(arrangedSubviews:[name,date,edited]); text.axis = .vertical; text.spacing=4
        arrow.image=UIImage(systemName:"chevron.right",withConfiguration:UIImage.SymbolConfiguration(pointSize:11,weight:.semibold))
        arrow.contentMode = .scaleAspectFit; arrow.widthAnchor.constraint(equalToConstant:12).isActive=true
        let head=UIStackView(arrangedSubviews:[badge,text,arrow]); head.alignment = .center; head.spacing=11
        track.addTarget(self,action:#selector(toggle),for:.touchUpInside)
        track.contentHorizontalAlignment = .trailing
        track.widthAnchor.constraint(lessThanOrEqualToConstant:231).isActive=true
        applySoft(track.heightAnchor.constraint(greaterThanOrEqualToConstant:44))
        let row=UIStackView(arrangedSubviews:[UIView(),track]); row.axis = .horizontal; row.alignment = .center; row.tag=81
        let layout=UIStackView(arrangedSubviews:[head,row]); layout.axis = .vertical; layout.spacing=1
        layout.translatesAutoresizingMaskIntoConstraints=false; box.addSubview(layout)
        NSLayoutConstraint.activate([box.leadingAnchor.constraint(equalTo:contentView.leadingAnchor,constant:18),
            box.trailingAnchor.constraint(equalTo:contentView.trailingAnchor,constant:-18),box.topAnchor.constraint(equalTo:contentView.topAnchor,constant:5),
            box.bottomAnchor.constraint(equalTo:contentView.bottomAnchor,constant:-5),
            layout.leadingAnchor.constraint(equalTo:box.leadingAnchor,constant:13),layout.trailingAnchor.constraint(equalTo:box.trailingAnchor,constant:-11),
            layout.topAnchor.constraint(equalTo:box.topAnchor,constant:11),layout.bottomAnchor.constraint(equalTo:box.bottomAnchor,constant:-10)])
    }
    required init?(coder:NSCoder){fatalError()}
    override func prepareForReuse(){
        super.prepareForReuse(); represented=nil; onToggle=nil
        track.imageView?.layer.removeAnimation(forKey:"record-spin")
        track.accessibilityValue=nil
    }
    func apply(_ song:Song,track audio:Track?,selected:Bool,playing:Bool,action:(()->Void)?){
        represented=song.id; Night.panelize(box,radius:20,opacity:0.91)
        name.text=song.name; name.font=song.titleFace.font(.text,size:19)
        let shownDate=song.manualDate?.formatted ?? Night.day.string(from:song.composed)
        date.text=(song.kind == .song ? "Создана " : "Дата ")+shownDate
        edited.text=song.saved ? "Изменено "+Night.editTime.string(from:song.updated) : "Новая запись"
        chapter.image=UIImage(systemName:song.kind == .song ? "music.note":"photo.on.rectangle")
        chapter.tintColor=Night.teal; arrow.tintColor=Night.muted
        box.viewWithTag(79)?.backgroundColor=Night.teal.withAlphaComponent(0.13)
        showTrack(audio,selected:selected,playing:playing,action:action)
    }
    func showTrack(_ audio:Track?,selected:Bool,playing:Bool,action:(()->Void)?){
        box.viewWithTag(81)?.isHidden=audio==nil
        onToggle=action
        guard let audio=audio else{track.imageView?.layer.removeAnimation(forKey:"record-spin");return}
        var config=UIButton.Configuration.plain()
        config.image=Self.disc; config.imagePlacement = .trailing; config.imagePadding=7
        config.title=audio.title; config.baseForegroundColor=selected && playing ? Night.teal:Night.muted
        config.contentInsets=NSDirectionalEdgeInsets(top:3,leading:6,bottom:3,trailing:2)
        config.titleTextAttributesTransformer=UIConfigurationTextAttributesTransformer{incoming in var a=incoming;a.font = .systemFont(ofSize:13,weight:.medium);return a}
        track.configuration=config; track.titleLabel?.lineBreakMode = .byTruncatingTail
        track.accessibilityLabel=(selected && playing ? "Пауза: ":"Воспроизвести: ")+audio.title
        track.layoutIfNeeded()
        if selected && playing && !UIAccessibility.isReduceMotionEnabled {
            let spin=CABasicAnimation(keyPath:"transform.rotation.z"); spin.fromValue=0; spin.toValue=Double.pi*2; spin.duration=3.5; spin.repeatCount = .infinity
            if track.imageView?.layer.animation(forKey:"record-spin")==nil{track.imageView?.layer.add(spin,forKey:"record-spin")}
        } else {track.imageView?.layer.removeAnimation(forKey:"record-spin")}
    }
    @objc private func toggle(){onToggle?()}
    private static let disc:UIImage=UIGraphicsImageRenderer(size:CGSize(width:23,height:23)).image{d in
        let c=d.cgContext
        c.setStrokeColor(UIColor.black.cgColor); c.setLineWidth(1.45)
        for size in [21.0,12.7,3.8] {let p=(23-size)/2;c.strokeEllipse(in:CGRect(x:p,y:p,width:size,height:size))}
        c.setFillColor(UIColor.black.cgColor); c.fillEllipse(in:CGRect(x:15.7,y:4.7,width:2.1,height:2.1))
    }.withRenderingMode(.alwaysTemplate)
}

final class Home:UIViewController,UITableViewDataSource,UITableViewDelegate,UISearchBarDelegate,UIDocumentPickerDelegate {
    private let book:Notebook, table=UITableView(), search=UISearchBar()
    private let sections=UISegmentedControl(items:SongKind.allCases.map(\.tabTitle))
    private let emptyCard=UIStackView(), empty=Night.label(20,.semibold), emptyHint=Night.label(14,.regular,Night.muted)
    private let emptyArt=UIImageView(), footer=UIStackView(), settings=UIButton(type:.system), music=UIButton(type:.system)
    private var section=SongKind.song, visible:[Song]=[], queries:[SongKind:String]=[:], notified=false
    private var attachmentFor:UUID?, loadingTrack=false
    private let player=Music.shared
    init(_ book:Notebook){self.book=book;super.init(nibName:nil,bundle:nil)}
    required init?(coder:NSCoder){fatalError()}
    override func viewDidLoad(){
        super.viewDidLoad(); sky(); title="My SonText"; navigationItem.backButtonTitle="Назад"
        navigationItem.rightBarButtonItem=UIBarButtonItem(image:UIImage(systemName:"plus.circle.fill",withConfiguration:UIImage.SymbolConfiguration(pointSize:24,weight:.medium)),style:.plain,target:self,action:#selector(newEntry))
        navigationItem.rightBarButtonItem?.accessibilityLabel="Добавить запись"
        sections.selectedSegmentIndex=0; sections.accessibilityLabel="Тип записей"
        sections.addTarget(self,action:#selector(changeSection),for:.valueChanged)
        search.searchBarStyle = .minimal; search.delegate=self; search.returnKeyType = .search
        search.searchTextField.autocapitalizationType = .none; search.searchTextField.autocorrectionType = .no
        search.searchTextField.smartQuotesType = .no; search.searchTextField.smartDashesType = .no
        if #available(iOS 17.0,*){search.searchTextField.inlinePredictionType = .no}
        table.backgroundColor = .clear; table.separatorStyle = .none; table.keyboardDismissMode = .onDrag
        table.dataSource=self; table.delegate=self; table.rowHeight=UITableView.automaticDimension; table.estimatedRowHeight=104
        table.register(SongCell.self,forCellReuseIdentifier:"song")
        table.contentInset.top=2
        empty.textAlignment = .center; empty.numberOfLines=0
        emptyHint.textAlignment = .center; emptyHint.numberOfLines=0
        emptyArt.contentMode = .scaleAspectFit; emptyArt.isAccessibilityElement=false
        emptyArt.heightAnchor.constraint(equalToConstant:33).isActive=true
        emptyCard.axis = .vertical; emptyCard.alignment = .center; emptyCard.spacing=8; emptyCard.isUserInteractionEnabled=false
        [emptyArt,empty,emptyHint].forEach{emptyCard.addArrangedSubview($0)}
        footer.axis = .horizontal; footer.distribution = .fillEqually; footer.spacing=1
        footer.addArrangedSubview(settings); footer.addArrangedSubview(music)
        settings.addTarget(self,action:#selector(showSettings),for:.touchUpInside); music.addTarget(self,action:#selector(showMusic),for:.touchUpInside)
        for v in [sections,search,table,emptyCard,footer] as [UIView]{view.addSubview(v);v.translatesAutoresizingMaskIntoConstraints=false}
        let g=view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([sections.topAnchor.constraint(equalTo:g.topAnchor,constant:9),sections.leadingAnchor.constraint(equalTo:g.leadingAnchor,constant:18),sections.trailingAnchor.constraint(equalTo:g.trailingAnchor,constant:-18),sections.heightAnchor.constraint(greaterThanOrEqualToConstant:38),
            search.topAnchor.constraint(equalTo:sections.bottomAnchor,constant:6),search.leadingAnchor.constraint(equalTo:g.leadingAnchor,constant:10),search.trailingAnchor.constraint(equalTo:g.trailingAnchor,constant:-10),
            table.topAnchor.constraint(equalTo:search.bottomAnchor,constant:5),table.leadingAnchor.constraint(equalTo:g.leadingAnchor),table.trailingAnchor.constraint(equalTo:g.trailingAnchor),table.bottomAnchor.constraint(equalTo:footer.topAnchor,constant:-5),
            emptyCard.centerXAnchor.constraint(equalTo:g.centerXAnchor),emptyCard.centerYAnchor.constraint(equalTo:g.centerYAnchor),emptyCard.leadingAnchor.constraint(greaterThanOrEqualTo:g.leadingAnchor,constant:23),emptyCard.trailingAnchor.constraint(lessThanOrEqualTo:g.trailingAnchor,constant:-23),
            footer.leadingAnchor.constraint(equalTo:g.leadingAnchor,constant:18),footer.trailingAnchor.constraint(equalTo:g.trailingAnchor,constant:-18),footer.bottomAnchor.constraint(equalTo:view.keyboardLayoutGuide.topAnchor,constant:-8),footer.heightAnchor.constraint(greaterThanOrEqualToConstant:56)])
        let center=NotificationCenter.default
        center.addObserver(self,selector:#selector(playerChanged),name:Music.changed,object:player)
        center.addObserver(self,selector:#selector(playerChanged),name:UIAccessibility.reduceMotionStatusDidChangeNotification,object:nil)
    }
    override func viewWillAppear(_ animated:Bool){
        super.viewWillAppear(animated); sky(); Night.navigation(navigationController)
        sections.backgroundColor=Night.panel.withAlphaComponent(0.90)
        sections.selectedSegmentTintColor=Night.line
        sections.setTitleTextAttributes([.foregroundColor:Night.muted,.font:UIFont.systemFont(ofSize:14,weight:.medium)],for:.normal)
        sections.setTitleTextAttributes([.foregroundColor:Night.white,.font:UIFont.systemFont(ofSize:14,weight:.semibold)],for:.selected)
        search.searchTextField.backgroundColor=Night.panel.withAlphaComponent(0.92)
        search.searchTextField.textColor=Night.white; playerChanged(); refresh()
    }
    override func viewDidAppear(_ animated:Bool){
        super.viewDidAppear(animated)
        if book.loadError != nil && !notified {notified=true;problem(NotebookError.blocked,title:"Не удалось открыть тексты")}
    }
    private func tab(_ b:UIButton,_ title:String,_ icon:String){
        var c=UIButton.Configuration.plain(); c.title=title; c.baseForegroundColor=Night.teal
        c.image=UIImage(systemName:icon,withConfiguration:UIImage.SymbolConfiguration(pointSize:18,weight:.medium))
        c.imagePlacement = .top; c.imagePadding=4; c.contentInsets=NSDirectionalEdgeInsets(top:6,leading:4,bottom:6,trailing:4)
        c.titleTextAttributesTransformer=UIConfigurationTextAttributesTransformer{incoming in var value=incoming;value.font = .systemFont(ofSize:12,weight:.semibold);return value}
        b.configuration=c; b.accessibilityLabel=title
    }
    @objc private func playerChanged(){
        Night.panelize(footer,radius:20)
        tab(settings,"Настройки","gearshape")
        tab(music,"Музыка",player.playing ? "opticaldisc.fill":"opticaldisc")
        music.accessibilityValue=player.playing ? "Сейчас играет":nil
        for row in table.visibleCells {
            guard let cell=row as? SongCell,let id=cell.represented,let song=book.songs.first(where:{$0.id==id}) else{continue}
            let audio=track(of:song)
            cell.showTrack(audio,selected:audio?.id==player.chosen,playing:player.playing,action:playAction(for:audio))
        }
    }
    private func track(of song:Song)->Track?{song.trackID.flatMap{id in player.tracks.first{$0.id==id}}}
    private func playAction(for audio:Track?)->(() -> Void)? {
        guard let id=audio?.id else{return nil}
        return {[weak self] in self?.player.toggleTrack(id)}
    }
    private func refresh(){
        visible=book.filtered(search.text ?? "",kind:section); table.reloadData()
        search.placeholder=section == .song ? "Поиск по названию песни" : "Поиск по названию момента"
        let noNotes = book.filtered("",kind:section).isEmpty
        empty.text=noNotes ? (section == .song ? "Нету текстов." : "Пока нет моментов.") : "Ничего не найдено."
        emptyHint.text=noNotes ? "Нажми +, чтобы добавить запись." : "Попробуй другое название."
        emptyArt.image=UIImage(systemName:noNotes ? (section == .song ? "music.note.list":"book.closed"):"magnifyingglass",withConfiguration:UIImage.SymbolConfiguration(pointSize:28,weight:.light))
        emptyArt.tintColor=Night.teal; emptyCard.isHidden = !visible.isEmpty
    }
    @objc private func changeSection(){
        queries[section]=search.text ?? ""
        guard SongKind.allCases.indices.contains(sections.selectedSegmentIndex) else{return}
        section=SongKind.allCases[sections.selectedSegmentIndex]; search.text=queries[section] ?? ""; refresh()
        table.setContentOffset(.zero,animated:false)
    }
    func searchBar(_ searchBar:UISearchBar,textDidChange searchText:String){queries[section]=searchText;refresh()}
    func searchBarSearchButtonClicked(_ searchBar:UISearchBar){searchBar.resignFirstResponder()}
    func tableView(_ tableView:UITableView,numberOfRowsInSection section:Int)->Int{visible.count}
    func tableView(_ tableView:UITableView,cellForRowAt path:IndexPath)->UITableViewCell{
        let cell=tableView.dequeueReusableCell(withIdentifier:"song",for:path) as! SongCell
        let song=visible[path.row],audio=track(of:song)
        cell.apply(song,track:audio,selected:audio?.id==player.chosen,playing:player.playing,action:playAction(for:audio))
        return cell
    }
    func tableView(_ tableView:UITableView,didSelectRowAt path:IndexPath){
        guard visible.indices.contains(path.row) else{return}
        search.resignFirstResponder(); let song=visible[path.row]
        let dest:UIViewController=song.saved ? Reader(book,song.id):Editor(book,song)
        navigationController?.pushViewController(dest,animated:true)
    }
    func tableView(_ tableView:UITableView,contextMenuConfigurationForRowAt path:IndexPath,point:CGPoint)->UIContextMenuConfiguration?{
        guard visible.indices.contains(path.row) else{return nil}
        let song=visible[path.row]
        return UIContextMenuConfiguration(identifier:nil,previewProvider:nil){[weak self] _ in
            var actions:[UIMenuElement]=[]
            if song.kind == .song{
                actions.append(UIAction(title:song.trackID==nil ? "Прикрепить песню":"Заменить песню",image:UIImage(systemName:"paperclip")){[weak self] _ in self?.pickTrack(for:song.id)})
                if song.trackID != nil{actions.append(UIAction(title:"Открепить песню",image:UIImage(systemName:"link.badge.minus")){[weak self] _ in
                    guard let self=self else{return}; do{try self.book.setTrack(on:song.id,to:nil);self.refresh()}catch{self.problem(error)}
                })}
            }
            actions.append(UIAction(title:"Удалить запись",image:UIImage(systemName:"trash"),attributes:.destructive){[weak self] _ in self?.confirmRemoval(song)})
            return UIMenu(title:"",children:actions)
        }
    }
    private func confirmRemoval(_ song:Song){
        let prompt=UIAlertController(title:"Удалить «\(song.name)»?",message:"Текст этой записи будет удалён. Музыка останется в плеере.",preferredStyle:.alert)
        prompt.addAction(UIAlertAction(title:"Отмена",style:.cancel))
        prompt.addAction(UIAlertAction(title:"Удалить",style:.destructive){[weak self] _ in
            guard let self=self else{return}
            do{
                let deleted=try self.book.delete(id:song.id)
                if self.book.loadError == nil {JournalPhotos.discard(Set(deleted.lyrics.photos.map(\.id)),keeping:self.book.referencedPhotoIDs)}
                self.refresh()
            }catch{self.problem(error,title:"Не удалось удалить")}
        })
        present(prompt,animated:true)
    }
    private func pickTrack(for id:UUID){
        guard !loadingTrack,book.songs.contains(where:{$0.id==id && $0.kind == .song}) else{return}
        search.resignFirstResponder(); attachmentFor=id
        let picker=UIDocumentPickerViewController(forOpeningContentTypes:[.audio],asCopy:true)
        picker.allowsMultipleSelection=false; picker.delegate=self; present(picker,animated:true)
    }
    func documentPickerWasCancelled(_ controller:UIDocumentPickerViewController){attachmentFor=nil}
    func documentPicker(_ controller:UIDocumentPickerViewController,didPickDocumentsAt urls:[URL]){
        guard let file=urls.first,let id=attachmentFor else{return}
        attachmentFor=nil;loadingTrack=true
        DispatchQueue.global(qos:.userInitiated).async {
            let staged=Result{try Music.stage(file)}
            DispatchQueue.main.async{[weak self] in
                guard let self=self else{if let pair=try? staged.get(){try? FileManager.default.removeItem(at:pair.1)};return}
                self.loadingTrack=false
                do{
                    let pair=try staged.get()
                    guard self.book.songs.contains(where:{$0.id==id && $0.kind == .song}) else{
                        try? FileManager.default.removeItem(at:pair.1); throw NotebookError.missing
                    }
                    let actual=try self.player.retain(pair.0,pair.1,reuseExisting:true)
                    try self.book.setTrack(on:id,to:actual.id); self.refresh()
                }catch{self.problem(error,title:"Не удалось прикрепить песню")}
            }
        }
    }
    @objc private func showSettings(){search.resignFirstResponder();navigationController?.pushViewController(SettingsPage(),animated:true)}
    @objc private func showMusic(){search.resignFirstResponder();navigationController?.pushViewController(MusicPage(book),animated:true)}
    @objc private func newEntry(){
        search.resignFirstResponder()
        let form=Composer(); form.modalPresentationStyle = .overFullScreen; form.modalTransitionStyle = .crossDissolve
        form.onCreate={[weak self] name,date,kind,face in
            guard let self=self else{return}
            try self.book.create(name:name,date:date,kind:kind,titleFace:face)
            self.section=kind; self.sections.selectedSegmentIndex=SongKind.allCases.firstIndex(of:kind) ?? 0
            self.queries[kind]=""; self.search.text=""; self.refresh()
            self.table.setContentOffset(.zero,animated:false)
        }
        present(form,animated:!UIAccessibility.isReduceMotionEnabled)
    }
}
