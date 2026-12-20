import UIKit
import UniformTypeIdentifiers

final class MusicPage:UIViewController,UITableViewDataSource,UITableViewDelegate,UIDocumentPickerDelegate {
    private let music = Music.shared
    private let book:Notebook
    init(_ book:Notebook){self.book = book; super.init(nibName:nil,bundle:nil)}
    required init?(coder:NSCoder){fatalError()}
    private let table = UITableView(), empty = UIStackView(), contents = UIStackView(), footer = UIView()
    private let addCenter = UIButton(type:.system), message = Night.label(23,.medium), filesMessage = Night.label(14,.medium,Night.muted)
    private let now = Night.label(15,.semibold), state = Night.label(12,.regular,Night.muted)
    private let playButton = UIButton(type:.system), nextButton = UIButton(type:.system), repeatButton = UIButton(type:.system)
    private var busy = false
    override func viewDidLoad(){
        super.viewDidLoad(); sky(); title = "Музыка"; navigationItem.backButtonTitle = "Назад"
        var red = UIButton.Configuration.filled(); red.title = "Добавить"; red.image = UIImage(systemName:"plus"); red.imagePadding = 7; red.baseForegroundColor = .white; red.baseBackgroundColor = Night.red; red.cornerStyle = .capsule
        red.contentInsets = NSDirectionalEdgeInsets(top:12,leading:23,bottom:12,trailing:23)
        addCenter.configuration = red; addCenter.addTarget(self,action:#selector(pick),for:.touchUpInside)
        let disc = UIImageView(image:UIImage(systemName:"opticaldisc",withConfiguration:UIImage.SymbolConfiguration(pointSize:35,weight:.light)))
        disc.tintColor = Night.teal; disc.isAccessibilityElement = false
        message.text = "Пусто."; message.textAlignment = .center
        empty.axis = .vertical; empty.alignment = .center; empty.spacing = 13
        [disc,message,addCenter].forEach{ empty.addArrangedSubview($0) }; empty.setCustomSpacing(19,after:message)
        table.backgroundColor = .clear; table.separatorColor = Night.line; table.dataSource = self; table.delegate = self
        table.rowHeight = UITableView.automaticDimension; table.estimatedRowHeight = 62; table.contentInset.top = 6
        filesMessage.numberOfLines = 0; filesMessage.textAlignment = .center
        buildPlayer()
        contents.axis = .vertical; contents.spacing = 10
        [filesMessage,table,footer].forEach{contents.addArrangedSubview($0)}
        for v in [contents,empty] { view.addSubview(v); v.translatesAutoresizingMaskIntoConstraints = false }
        let g = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([contents.leadingAnchor.constraint(equalTo:g.leadingAnchor,constant:12),contents.trailingAnchor.constraint(equalTo:g.trailingAnchor,constant:-12),contents.topAnchor.constraint(equalTo:g.topAnchor,constant:6),contents.bottomAnchor.constraint(equalTo:g.bottomAnchor,constant:-9),empty.centerXAnchor.constraint(equalTo:g.centerXAnchor),empty.centerYAnchor.constraint(equalTo:g.centerYAnchor),empty.leadingAnchor.constraint(greaterThanOrEqualTo:g.leadingAnchor,constant:20),empty.trailingAnchor.constraint(lessThanOrEqualTo:g.trailingAnchor,constant:-20)])
        NotificationCenter.default.addObserver(self,selector:#selector(refresh),name:Music.changed,object:music)
        refresh()
    }
    override func viewWillAppear(_ animated:Bool){super.viewWillAppear(animated); sky(); Night.navigation(navigationController); refresh()}
    private func buildPlayer(){
        Night.panelize(footer)
        now.numberOfLines = 1; state.numberOfLines = 1
        let titles = UIStackView(arrangedSubviews:[now,state]); titles.axis = .vertical; titles.spacing = 3
        let controls = UIStackView(arrangedSubviews:[playButton,nextButton,repeatButton]); controls.axis = .horizontal; controls.spacing = 0
        playButton.addTarget(self,action:#selector(toggle),for:.touchUpInside)
        nextButton.addTarget(self,action:#selector(playNextTrack),for:.touchUpInside)
        repeatButton.addTarget(self,action:#selector(loop),for:.touchUpInside)
        configure(nextButton,image:"forward.end.fill",label:"Следующий трек")
        let s = UIStackView(arrangedSubviews:[titles,controls]); s.alignment = .center; s.spacing = 6
        for b in [playButton,nextButton,repeatButton] {
            b.widthAnchor.constraint(equalToConstant:44).isActive = true; applySoft(b.heightAnchor.constraint(equalToConstant:44))
        }
        s.translatesAutoresizingMaskIntoConstraints = false; footer.addSubview(s)
        NSLayoutConstraint.activate([s.topAnchor.constraint(equalTo:footer.topAnchor,constant:7),s.bottomAnchor.constraint(equalTo:footer.bottomAnchor,constant:-7),s.leadingAnchor.constraint(equalTo:footer.leadingAnchor,constant:14),s.trailingAnchor.constraint(equalTo:footer.trailingAnchor,constant:-8)])
    }
    private func configure(_ b:UIButton,image:String,label:String){
        b.setImage(UIImage(systemName:image,withConfiguration:UIImage.SymbolConfiguration(pointSize:18,weight:.medium)),for:.normal)
        b.accessibilityLabel = label; b.tintColor = Night.teal
    }
    @objc private func refresh(){
        let noTracks = music.tracks.isEmpty
        empty.isHidden = !noTracks; table.isHidden = noTracks; addCenter.isEnabled = !busy
        if var red = addCenter.configuration { red.title = busy ? "Добавляем…" : "Добавить"; addCenter.configuration = red }
        if noTracks { navigationItem.rightBarButtonItem = nil; message.text = "Пусто." }
        else {
            let item = UIBarButtonItem(title:busy ? "Добавляем…" : "Добавить",style:.plain,target:self,action:#selector(pick))
            item.isEnabled = !busy; navigationItem.rightBarButtonItem = item
        }
        filesMessage.text = music.error ?? (music.damaged ? "Список не читается. Аудиофайлы не изменены." : nil)
        filesMessage.isHidden = filesMessage.text == nil
        let selected = music.selected; footer.isHidden = selected == nil; Night.panelize(footer)
        now.text = selected?.title
        if selected != nil { state.text = music.playing ? "Воспроизводится" : "На паузе" }
        configure(playButton,image:music.playing ? "pause.fill":"play.fill",label:music.playing ? "Пауза":"Воспроизвести")
        configure(repeatButton,image:music.repeats ? "repeat.1":"repeat",label:"Повтор текущего трека")
        repeatButton.tintColor = music.repeats ? Night.green : Night.muted; repeatButton.accessibilityValue = music.repeats ? "Включён":"Выключен"
        table.reloadData()
    }
    @objc private func toggle(){music.toggle()}
    @objc private func playNextTrack(){music.next()}
    @objc private func loop(){music.toggleRepeat()}
    func tableView(_ tableView:UITableView,numberOfRowsInSection section:Int)->Int {music.tracks.count}
    func tableView(_ tableView:UITableView,cellForRowAt path:IndexPath)->UITableViewCell{
        let cell = tableView.dequeueReusableCell(withIdentifier:"Track") ?? UITableViewCell(style:.subtitle,reuseIdentifier:"Track")
        let item = music.tracks[path.row], chosen = item.id == music.chosen
        cell.backgroundColor = Night.panel.withAlphaComponent(chosen ? 0.9 : 0.68); cell.selectionStyle = .none; cell.tintColor = Night.teal
        cell.imageView?.image = UIImage(systemName:chosen && music.playing ? "waveform":"opticaldisc")
        cell.textLabel?.text = item.title; cell.textLabel?.font = .preferredFont(forTextStyle:.body); cell.textLabel?.textColor = chosen ? Night.teal : Night.white
        cell.textLabel?.adjustsFontForContentSizeCategory = true
        let t = Int(item.length.isFinite ? min(max(0,item.length),Double(Int32.max)) : 0)
        let duration = String(format:"%d:%02d",t/60,t%60)
        cell.detailTextLabel?.text = duration; cell.detailTextLabel?.textColor = Night.muted
        cell.accessibilityLabel = item.title + ", " + duration + (chosen ? (music.playing ? ", воспроизводится" : ", на паузе") : "")
        cell.accessibilityTraits = [.button]
        cell.accessibilityCustomActions = [UIAccessibilityCustomAction(name:"Удалить трек"){[weak self] _ in
            self?.confirmRemoval(item.id); return self != nil
        }]
        return cell
    }
    func tableView(_ tableView:UITableView,didSelectRowAt path:IndexPath){
        guard music.tracks.indices.contains(path.row) else { return }
        music.toggleTrack(music.tracks[path.row].id)
    }
    func tableView(_ tableView:UITableView,contextMenuConfigurationForRowAt path:IndexPath,point:CGPoint)->UIContextMenuConfiguration? {
        guard music.tracks.indices.contains(path.row) else { return nil }
        let track = music.tracks[path.row]
        return UIContextMenuConfiguration(identifier:nil,previewProvider:nil){[weak self] _ in
            UIMenu(title:track.title,children:[
                UIAction(title:"Удалить",image:UIImage(systemName:"trash"),attributes:.destructive){[weak self] _ in
                    self?.confirmRemoval(track.id)
                }
            ])
        }
    }
    private func confirmRemoval(_ id:UUID){
        guard let track = music.tracks.first(where:{$0.id == id}) else { return }
        if book.isTrackReferenced(id){
            let alert = UIAlertController(title:"Трек используется",message:"Сначала открепи трек от всех записей.",preferredStyle:.alert)
            alert.addAction(UIAlertAction(title:"Понятно",style:.default)); present(alert,animated:true); return
        }
        let alert = UIAlertController(title:"Удалить трек?",message:"«" + track.title + "» будет удалён из приложения. Исходный файл останется в «Файлах».",preferredStyle:.alert)
        alert.addAction(UIAlertAction(title:"Отмена",style:.cancel))
        alert.addAction(UIAlertAction(title:"Удалить",style:.destructive){[weak self] _ in
            guard let self = self else { return }
            do { try self.music.remove(id,referenced:self.book.isTrackReferenced(id)) }
            catch { self.problem(error) }
        })
        present(alert,animated:true)
    }
    @objc private func pick(){
        guard !busy else {return}
        let picker = UIDocumentPickerViewController(forOpeningContentTypes:[.audio],asCopy:true)
        picker.allowsMultipleSelection = true; picker.delegate = self; present(picker,animated:true)
    }
    func documentPicker(_ controller:UIDocumentPickerViewController,didPickDocumentsAt urls:[URL]){
        guard !urls.isEmpty else {return}
        busy = true; refresh()
        DispatchQueue.global(qos:.userInitiated).async {
            let jobs = urls.map{ url in Result { try Music.stage(url) } }
            DispatchQueue.main.async{ [weak self] in
                var failures:[String] = []; var success = 0
                for (n,item) in jobs.enumerated(){
                    do { let pair = try item.get(); try Music.shared.retain(pair.0,pair.1); success += 1 }
                    catch {failures.append(urls[n].lastPathComponent + ": " + error.localizedDescription)}
                }
                self?.busy = false; self?.refresh()
                if success > 0 { self?.table.setContentOffset(.zero,animated:false) }
                self?.importReport(failures,successes:success)
            }
        }
    }
}

final class RecordControl:UIButton {
    private let music = Music.shared
    override init(frame:CGRect){
        super.init(frame:frame)
        let single = UITapGestureRecognizer(target:self,action:#selector(tap))
        let double = UITapGestureRecognizer(target:self,action:#selector(jump))
        double.numberOfTapsRequired = 2; single.require(toFail:double)
        addGestureRecognizer(single); addGestureRecognizer(double)
        widthAnchor.constraint(equalToConstant:44).isActive = true
        heightAnchor.constraint(equalToConstant:44).isActive = true
        accessibilityLabel = "Управление музыкой"
        accessibilityHint = "Одно касание ставит на паузу или продолжает. Два касания включают следующий трек."
        accessibilityCustomActions = [UIAccessibilityCustomAction(name:"Следующий трек",target:self,selector:#selector(accessibleNext(_:)))]
        update()
    }
    required init?(coder:NSCoder){fatalError()}
    func update(){
        setImage(UIImage(systemName:"opticaldisc",withConfiguration:UIImage.SymbolConfiguration(pointSize:21,weight:.medium))?.withRenderingMode(.alwaysTemplate),for:.normal)
        tintColor = music.playing ? Night.teal : Night.muted
        accessibilityValue = music.selected.map{ $0.title + (music.playing ? ", играет" : ", пауза") }
        let pause = music.playing
        menu = UIMenu(title:"Музыка",children:[
            UIAction(title:pause ? "Пауза" : "Продолжить",image:UIImage(systemName:pause ? "pause.fill" : "play.fill")){[weak self] _ in self?.music.toggle()},
            UIAction(title:"Следующий трек",image:UIImage(systemName:"forward.end.fill")){[weak self] _ in self?.music.next()}
        ])
    }
    override func accessibilityActivate()->Bool { music.toggle(); return true }
    @objc private func accessibleNext(_ action:UIAccessibilityCustomAction)->Bool { music.next(); return true }
    @objc private func tap(){music.toggle()}
    @objc private func jump(){music.next()}
}
