import UIKit

final class PhotoInspector: UIViewController {
    private let placement: PhotoPlacement
    private let preview = UIImageView(), previewArea = UIView()
    private let scale = UISlider(), rotation = UISlider()
    private let sizeLabel = Night.label(15,.semibold), angleLabel = Night.label(15,.semibold)
    private let source: UIImage?
    private let done: (Double, Double) -> Void
    private let remove: () -> Void

    init(photo: PhotoPlacement, done: @escaping (Double, Double)->Void, remove: @escaping ()->Void) {
        placement = photo; self.done = done; self.remove = remove
        source = UIImage(contentsOfFile:JournalPhotos.url(photo.id).path) ?? UIImage(systemName:"photo")
        super.init(nibName:nil,bundle:nil)
    }
    required init?(coder:NSCoder){ return nil }
    override func viewDidLoad(){
        super.viewDidLoad(); sky(); title = "Фото момента"
        navigationItem.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem:.cancel,target:self,action:#selector(cancelPhoto))
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem:.done,target:self,action:#selector(savePhoto))
        Night.panelize(previewArea); previewArea.clipsToBounds = true
        preview.contentMode = .scaleAspectFit; preview.image = source
        preview.isAccessibilityElement = true; preview.accessibilityLabel = "Предпросмотр фото"
        previewArea.addSubview(preview)
        scale.minimumValue = 25; scale.maximumValue = 100
        scale.value = Float(placement.scale * 100); scale.accessibilityLabel = "Размер фото"
        rotation.minimumValue = -180; rotation.maximumValue = 180
        rotation.value = Float(placement.rotation); rotation.accessibilityLabel = "Поворот фото"
        for slider in [scale,rotation] {
            slider.minimumTrackTintColor = Night.teal
            slider.addTarget(self,action:#selector(updatePreview),for:.valueChanged)
        }
        let spin = UIButton(type:.system), trash = UIButton(type:.system)
        spin.setTitle("Повернуть на 90°",for:.normal); spin.addTarget(self,action:#selector(quarterTurn),for:.touchUpInside)
        trash.setTitle("Убрать фото",for:.normal); trash.tintColor = .systemPink
        trash.addTarget(self,action:#selector(confirmRemoval),for:.touchUpInside)
        let buttons = UIStackView(arrangedSubviews:[spin,trash]); buttons.distribution = .fillEqually
        buttons.heightAnchor.constraint(greaterThanOrEqualToConstant:44).isActive = true
        let stack = UIStackView(arrangedSubviews:[previewArea,sizeLabel,scale,angleLabel,rotation,buttons])
        stack.axis = .vertical; stack.spacing = 12; stack.translatesAutoresizingMaskIntoConstraints = false
        let scroll = UIScrollView(); scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll); scroll.addSubview(stack)
        let guide = view.safeAreaLayoutGuide, content = scroll.contentLayoutGuide
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo:guide.topAnchor),scroll.bottomAnchor.constraint(equalTo:guide.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo:guide.leadingAnchor),scroll.trailingAnchor.constraint(equalTo:guide.trailingAnchor),
            stack.topAnchor.constraint(equalTo:content.topAnchor,constant:14),stack.bottomAnchor.constraint(equalTo:content.bottomAnchor,constant:-20),
            stack.leadingAnchor.constraint(equalTo:content.leadingAnchor,constant:18),stack.trailingAnchor.constraint(equalTo:content.trailingAnchor,constant:-18),
            stack.widthAnchor.constraint(equalTo:scroll.frameLayoutGuide.widthAnchor,constant:-36),
            previewArea.heightAnchor.constraint(equalTo:previewArea.widthAnchor,multiplier:0.72)
        ])
        updatePreview()
    }
    override func viewDidLayoutSubviews(){super.viewDidLayoutSubviews(); updatePreview()}
    @objc private func updatePreview(){
        let size = Int(scale.value.rounded()), angle = Int(rotation.value.rounded())
        sizeLabel.text = "Размер · \(size)%"; angleLabel.text = "Поворот · \(angle)°"
        scale.accessibilityValue = "\(size)%"; rotation.accessibilityValue = "\(angle)°"
        guard let input = source, input.size.width > 0, input.size.height > 0 else { return }
        let area = previewArea.bounds.insetBy(dx:12,dy:12)
        guard area.width > 0, area.height > 0 else { return }
        let radians = CGFloat(angle) * .pi / 180
        let transform = CGAffineTransform(rotationAngle:radians)
        let rotated = CGRect(origin:.zero,size:input.size).applying(transform)
        let factor = min(area.width/max(1,rotated.width),area.height/max(1,rotated.height)) * CGFloat(size)/100
        preview.bounds = CGRect(origin:.zero,size:CGSize(width:input.size.width*factor,height:input.size.height*factor))
        preview.center = CGPoint(x:area.midX,y:area.midY); preview.transform = transform
    }
    @objc private func quarterTurn(){
        let next = rotation.value + 90
        rotation.value = next > 180 ? next - 360 : next
        updatePreview()
    }
    @objc private func cancelPhoto(){dismiss(animated:true)}
    @objc private func savePhoto(){dismiss(animated:true){[done,scale,rotation] in done(Double(scale.value.rounded()) / 100,Double(rotation.value.rounded()))}}
    @objc private func confirmRemoval(){
        let alert = UIAlertController(title:"Убрать фото из записи?",message:"Изменение сохранится, когда нажмёшь зелёную галочку в редакторе.",preferredStyle:.alert)
        alert.addAction(UIAlertAction(title:"Отмена",style:.cancel))
        alert.addAction(UIAlertAction(title:"Убрать",style:.destructive){[weak self] _ in
            guard let self = self else { return }; self.dismiss(animated:true,completion:self.remove)
        })
        present(alert,animated:true)
    }
}
