import SwiftUI
import AVFoundation
import AudioToolbox
import PhotosUI

// MARK: - SwiftUI Wrapper (Tam Ekran Olarak Sunulur)
struct QRScannerView: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    var onScan: (String) -> Void

    func makeUIViewController(context: Context) -> QRScannerViewController {
        let controller = QRScannerViewController()
        controller.onScan = onScan
        controller.onClose = { isPresented = false }
        return controller
    }

    func updateUIViewController(_ uiViewController: QRScannerViewController, context: Context) {}
}

// MARK: - Klasik Tam Ekran QR Tarayıcı
class QRScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate, PHPickerViewControllerDelegate {
    var onScan: ((String) -> Void)?
    var onClose: (() -> Void)?

    private var captureSession: AVCaptureSession?
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var hasScanned = false // çift tetikleme koruması

    // Arayüz öğeleri
    private let closeButton = UIButton(type: .system)
    private let torchButton = UIButton(type: .system)
    private let galleryButton = UIButton(type: .system)
    private let hintLabel = UILabel()
    private let maskLayer = CAShapeLayer()
    private let frameBorderLayer = CAShapeLayer()

    private var isTorchOn = false

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        setupOverlayUI()
        checkCameraPermission()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
        layoutScanWindow()

        let buttonSize: CGFloat = 40
        let topInset = view.safeAreaInsets.top + 14
        closeButton.frame = CGRect(x: 20, y: topInset, width: buttonSize, height: buttonSize)
        torchButton.frame = CGRect(x: view.bounds.width - 20 - buttonSize, y: topInset, width: buttonSize, height: buttonSize)
        
        galleryButton.frame = CGRect(
            x: (view.bounds.width - 200) / 2,
            y: hintLabel.frame.maxY + 16,
            width: 200,
            height: 44
        )
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopSession()
    }

    // MARK: - Tarama Penceresi (ekranın ortasındaki kare)

    private var scanWindowRect: CGRect {
        let side = min(view.bounds.width, view.bounds.height) * 0.68
        let origin = CGPoint(
            x: (view.bounds.width - side) / 2,
            y: (view.bounds.height - side) / 2 - 60 // alttaki ipucu yazısına yer aç
        )
        return CGRect(origin: origin, size: CGSize(width: side, height: side))
    }

    private func layoutScanWindow() {
        let holePath = UIBezierPath(roundedRect: scanWindowRect, cornerRadius: 18)
        let fullPath = UIBezierPath(rect: view.bounds)
        fullPath.append(holePath)

        maskLayer.path = fullPath.cgPath
        maskLayer.fillRule = .evenOdd
        maskLayer.fillColor = UIColor.black.withAlphaComponent(0.55).cgColor

        frameBorderLayer.path = UIBezierPath(roundedRect: scanWindowRect, cornerRadius: 18).cgPath
        frameBorderLayer.strokeColor = UIColor.white.cgColor
        frameBorderLayer.fillColor = UIColor.clear.cgColor
        frameBorderLayer.lineWidth = 2

        hintLabel.frame = CGRect(
            x: 24,
            y: scanWindowRect.maxY + 24,
            width: view.bounds.width - 48,
            height: 40
        )
    }

    // MARK: - Arayüz Kurulumu

    private func setupOverlayUI() {
        // Karartma katmanı (pencere dışını karartır)
        view.layer.addSublayer(maskLayer)
        view.layer.addSublayer(frameBorderLayer)

        // Kapat butonu (sol üst)
        closeButton.setImage(UIImage(systemName: "xmark"), for: .normal)
        closeButton.tintColor = .white
        closeButton.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        closeButton.layer.cornerRadius = 20
        closeButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        view.addSubview(closeButton)

        // Meşale butonu (sağ üst)
        torchButton.setImage(UIImage(systemName: "flashlight.off.fill"), for: .normal)
        torchButton.tintColor = .white
        torchButton.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        torchButton.layer.cornerRadius = 20
        torchButton.addTarget(self, action: #selector(toggleTorch), for: .touchUpInside)
        view.addSubview(torchButton)

        // İpucu yazısı
        hintLabel.text = "Menü QR kodunu kutunun içine tutun"
        hintLabel.textColor = .white
        hintLabel.font = .systemFont(ofSize: 15, weight: .medium)
        hintLabel.textAlignment = .center
        hintLabel.numberOfLines = 2
        view.addSubview(hintLabel)

        // Galeriden Seç Butonu
        galleryButton.setImage(UIImage(systemName: "photo.on.rectangle.angled"), for: .normal)
        galleryButton.setTitle(" Galeriden QR Seç", for: .normal)
        galleryButton.tintColor = .white
        galleryButton.setTitleColor(.white, for: .normal)
        galleryButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
        galleryButton.backgroundColor = UIColor.white.withAlphaComponent(0.2)
        galleryButton.layer.cornerRadius = 12
        galleryButton.addTarget(self, action: #selector(openPhotoPicker), for: .touchUpInside)
        view.addSubview(galleryButton)
    }

    @objc private func closeTapped() {
        stopSession()
        onClose?()
    }

    @objc private func toggleTorch() {
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return }
        do {
            try device.lockForConfiguration()
            device.torchMode = isTorchOn ? .off : .on
            device.unlockForConfiguration()
            isTorchOn.toggle()
            torchButton.setImage(UIImage(systemName: isTorchOn ? "flashlight.on.fill" : "flashlight.off.fill"), for: .normal)
        } catch {
            // Meşale açılamadıysa sessizce yut
        }
    }

    // MARK: - Galeriden QR Seçimi
    @objc private func openPhotoPicker() {
        var config = PHPickerConfiguration()
        config.filter = .images
        config.selectionLimit = 1
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = self
        present(picker, animated: true)
    }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let provider = results.first?.itemProvider,
              provider.canLoadObject(ofClass: UIImage.self) else { return }

        provider.loadObject(ofClass: UIImage.self) { [weak self] object, _ in
            guard let self = self, let image = object as? UIImage else { return }
            self.processQRCode(from: image)
        }
    }

    private func processQRCode(from image: UIImage) {
        guard let ciImage = CIImage(image: image) ?? (image.cgImage != nil ? CIImage(cgImage: image.cgImage!) : nil) else {
            DispatchQueue.main.async { self.showNoQRAlert() }
            return
        }

        let detector = CIDetector(ofType: CIDetectorTypeQRCode, context: nil, options: [CIDetectorAccuracy: CIDetectorAccuracyHigh])
        let features = detector?.features(in: ciImage) as? [CIQRCodeFeature]

        if let qrFeature = features?.first, let rawValue = qrFeature.messageString, !rawValue.isEmpty {
            DispatchQueue.main.async {
                self.handleScannedString(rawValue)
            }
        } else {
            DispatchQueue.main.async {
                self.showNoQRAlert()
            }
        }
    }

    private func showNoQRAlert() {
        let alert = UIAlertController(title: "QR Kod Bulunamadı", message: "Seçilen fotoğrafta geçerli bir QR kod tespit edilemedi.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Tamam", style: .default))
        present(alert, animated: true)
    }

    // MARK: - İzin Kontrolü

    private func checkCameraPermission() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            setupCamera()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    granted ? self?.setupCamera() : self?.showPermissionDenied()
                }
            }
        default:
            showPermissionDenied()
        }
    }

    private func showPermissionDenied() {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(container)

        let icon = UILabel()
        icon.text = "📷"
        icon.font = .systemFont(ofSize: 44)
        icon.textAlignment = .center
        icon.translatesAutoresizingMaskIntoConstraints = false

        let message = UILabel()
        message.text = "Kamera izni verilmedi. Menü QR kodlarını okutabilmek için Ayarlar'dan kamera erişimine izin verin."
        message.textColor = .white
        message.textAlignment = .center
        message.numberOfLines = 0
        message.font = .systemFont(ofSize: 15)
        message.translatesAutoresizingMaskIntoConstraints = false

        let settingsButton = UIButton(type: .system)
        settingsButton.setTitle("Ayarlara Git", for: .normal)
        settingsButton.setTitleColor(.black, for: .normal)
        settingsButton.titleLabel?.font = .boldSystemFont(ofSize: 15)
        settingsButton.backgroundColor = .white
        settingsButton.layer.cornerRadius = 10
        settingsButton.addTarget(self, action: #selector(openSettings), for: .touchUpInside)
        settingsButton.translatesAutoresizingMaskIntoConstraints = false

        let cancelButton = UIButton(type: .system)
        cancelButton.setTitle("Kapat", for: .normal)
        cancelButton.setTitleColor(.white, for: .normal)
        cancelButton.titleLabel?.font = .boldSystemFont(ofSize: 15)
        cancelButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        cancelButton.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(icon)
        container.addSubview(message)
        container.addSubview(settingsButton)
        container.addSubview(cancelButton)

        NSLayoutConstraint.activate([
            container.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            container.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            container.widthAnchor.constraint(equalToConstant: view.bounds.width - 60),

            message.topAnchor.constraint(equalTo: icon.bottomAnchor, constant: 16),
            message.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            message.trailingAnchor.constraint(equalTo: container.trailingAnchor),

            settingsButton.topAnchor.constraint(equalTo: message.bottomAnchor, constant: 28),
            settingsButton.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            settingsButton.widthAnchor.constraint(equalToConstant: 180),
            settingsButton.heightAnchor.constraint(equalToConstant: 46),

            cancelButton.topAnchor.constraint(equalTo: settingsButton.bottomAnchor, constant: 12),
            cancelButton.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            cancelButton.heightAnchor.constraint(equalToConstant: 40)
        ])
    }

    @objc private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }

    // MARK: - Kamera Kurulumu

    private func setupCamera() {
        // Fiziksel kamera kontrolü (simülatör koruması)
        guard let device = AVCaptureDevice.default(for: .video) else {
            showCameraUnavailable("Bu cihazda kamera bulunamadı. Galeriden QR seçebilirsiniz.")
            return
        }

        let session = AVCaptureSession()

        guard let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            showCameraUnavailable("Kamera başlatılamadı.")
            return
        }
        session.addInput(input)

        let metadataOutput = AVCaptureMetadataOutput()
        guard session.canAddOutput(metadataOutput) else {
            showCameraUnavailable("QR analizi başlatılamadı.")
            return
        }
        session.addOutput(metadataOutput)
        metadataOutput.setMetadataObjectsDelegate(self, queue: .main)
        metadataOutput.metadataObjectTypes = [.qr]

        // Canlı kamera görüntüsü
        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspectFill
        layer.frame = view.bounds
        // Overlay'lerin ALTINA ekle ki karartma ve butonlar üstte kalsın
        view.layer.insertSublayer(layer, at: 0)
        previewLayer = layer

        captureSession = session

        // Taramayı tüm kamera görüntüsü üzerinde etkinleştir (rectOfInterest kısıtlaması olmadan)
        DispatchQueue.global(qos: .userInitiated).async {
            session.startRunning()
        }
    }

    private func showCameraUnavailable(_ text: String) {
        hintLabel.text = text
    }

    private func stopSession() {
        guard let session = captureSession, session.isRunning else { return }
        DispatchQueue.global(qos: .userInitiated).async {
            session.stopRunning()
        }
    }

    // MARK: - Kamera ile QR Okunduğunda

    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        guard !hasScanned,
              let object = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              object.type == .qr,
              let rawValue = object.stringValue else { return }

        handleScannedString(rawValue)
    }

    // MARK: - Ortak QR Verisi İşleme & Yönlendirme

    private func handleScannedString(_ rawValue: String) {
        guard !hasScanned else { return }
        hasScanned = true
        stopSession()

        var value = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        // Eğer QR kodu sadece alan adı içeriyorsa (örn: qr.menu.com/123), otomatik https:// ekle
        if !value.lowercased().hasPrefix("http://") && !value.lowercased().hasPrefix("https://") {
            value = "https://" + value
        }

        // Titreşim + ses
        AudioServicesPlaySystemSound(SystemSoundID(kSystemSoundID_Vibrate))
        UINotificationFeedbackGenerator().notificationOccurred(.success)

        // Kullanıcı donmuş kareyi görsün diye kısa gecikmeyle kapat
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            self?.onScan?(value)
            self?.onClose?()
        }
    }
}
