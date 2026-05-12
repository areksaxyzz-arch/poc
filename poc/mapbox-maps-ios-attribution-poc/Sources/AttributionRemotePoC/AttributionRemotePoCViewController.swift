import UIKit
import MapboxMaps

final class AttributionRemotePoCViewController: UIViewController {
    private struct TileJSONDocument: Decodable {
        let attribution: String?
    }

    private enum ExampleURL {
        static let malicious = "https://YOUR_HOST.example/osm-malicious.tilejson"
        static let benign = "https://YOUR_HOST.example/osm-benign.tilejson"
    }

    private let sourceId = "remote-attribution-source"
    private let layerId = "remote-attribution-layer"

    private var cancelables = Set<AnyCancelable>()
    private var mapView: MapView!
    private var mapLoaded = false
    private var pendingTileJSONURL: URL?
    private var didAttemptAutorun = false

    private let panel = UIVisualEffectView(effect: UIBlurEffect(style: .systemChromeMaterial))
    private let summaryLabel = UILabel()
    private let urlField = UITextField()
    private let statusLabel = UILabel()
    private let networkTextView = UITextView()
    private let maliciousPresetButton = UIButton(type: .system)
    private let benignPresetButton = UIButton(type: .system)
    private let loadButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Remote Attribution PoC"
        view.backgroundColor = .systemBackground

        setupMapView()
        setupOverlay()
        prefill(urlString: ExampleURL.malicious)
        renderInitialInstructions()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        maybeAutorunFromEnvironment()
    }

    private func setupMapView() {
        let cameraOptions = CameraOptions(
            center: CLLocationCoordinate2D(latitude: 40.0, longitude: -74.5),
            zoom: 2
        )
        let mapInitOptions = MapInitOptions(cameraOptions: cameraOptions, styleURI: .standard)

        // This intentionally uses the default initializer so the SDK installs
        // DefaultAttributionURLOpener with no scheme allowlist.
        mapView = MapView(frame: view.bounds, mapInitOptions: mapInitOptions)
        mapView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(mapView)

        mapView.mapboxMap.onMapLoaded.observeNext { [weak self] _ in
            guard let self else { return }
            self.mapLoaded = true
            self.updateStatus("Base map loaded. Paste a remote TileJSON URL and tap Load.")

            if let pendingTileJSONURL {
                self.pendingTileJSONURL = nil
                self.loadRemoteTileJSON(from: pendingTileJSONURL)
            }
        }.store(in: &cancelables)
    }

    private func setupOverlay() {
        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.layer.cornerRadius = 14
        panel.clipsToBounds = true
        view.addSubview(panel)

        summaryLabel.translatesAutoresizingMaskIntoConstraints = false
        summaryLabel.font = .preferredFont(forTextStyle: .headline)
        summaryLabel.numberOfLines = 0
        summaryLabel.text = "Remote TileJSON attribution -> default iOS attribution opener -> external helper app"
        summaryLabel.isAccessibilityElement = true
        summaryLabel.accessibilityIdentifier = "summary-label"

        urlField.translatesAutoresizingMaskIntoConstraints = false
        urlField.borderStyle = .roundedRect
        urlField.autocapitalizationType = .none
        urlField.autocorrectionType = .no
        urlField.clearButtonMode = .whileEditing
        urlField.keyboardType = .URL
        urlField.placeholder = "https://host.example/osm-malicious.tilejson"
        urlField.accessibilityIdentifier = "tilejson-url-field"

        maliciousPresetButton.translatesAutoresizingMaskIntoConstraints = false
        maliciousPresetButton.setTitle("Preset malicious", for: .normal)
        maliciousPresetButton.addTarget(self, action: #selector(useMaliciousPreset), for: .touchUpInside)
        maliciousPresetButton.accessibilityIdentifier = "preset-malicious"

        benignPresetButton.translatesAutoresizingMaskIntoConstraints = false
        benignPresetButton.setTitle("Preset benign", for: .normal)
        benignPresetButton.addTarget(self, action: #selector(useBenignPreset), for: .touchUpInside)
        benignPresetButton.accessibilityIdentifier = "preset-benign"

        loadButton.translatesAutoresizingMaskIntoConstraints = false
        loadButton.setTitle("Load remote TileJSON", for: .normal)
        loadButton.addTarget(self, action: #selector(loadTapped), for: .touchUpInside)
        loadButton.accessibilityIdentifier = "load-remote-tilejson"

        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusLabel.font = .preferredFont(forTextStyle: .subheadline)
        statusLabel.numberOfLines = 0
        statusLabel.isAccessibilityElement = true
        statusLabel.accessibilityIdentifier = "status-label"

        networkTextView.translatesAutoresizingMaskIntoConstraints = false
        networkTextView.backgroundColor = .clear
        networkTextView.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        networkTextView.isEditable = false
        networkTextView.isScrollEnabled = true
        networkTextView.textContainerInset = .zero
        networkTextView.textContainer.lineFragmentPadding = 0
        networkTextView.isAccessibilityElement = true
        networkTextView.accessibilityIdentifier = "network-preview"

        let buttonRow = UIStackView(arrangedSubviews: [maliciousPresetButton, benignPresetButton, loadButton])
        buttonRow.translatesAutoresizingMaskIntoConstraints = false
        buttonRow.axis = .horizontal
        buttonRow.spacing = 8
        buttonRow.distribution = .fillEqually

        let stack = UIStackView(arrangedSubviews: [summaryLabel, urlField, buttonRow, statusLabel, networkTextView])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 10
        panel.contentView.addSubview(stack)

        NSLayoutConstraint.activate([
            panel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            panel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            panel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),

            stack.topAnchor.constraint(equalTo: panel.contentView.topAnchor, constant: 14),
            stack.leadingAnchor.constraint(equalTo: panel.contentView.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: panel.contentView.trailingAnchor, constant: -14),
            stack.bottomAnchor.constraint(equalTo: panel.contentView.bottomAnchor, constant: -14),

            networkTextView.heightAnchor.constraint(equalToConstant: 180)
        ])
    }

    private func renderInitialInstructions() {
        updateStatus("Use a real HTTPS-hosted TileJSON for the final recording. Do not use a hardcoded attribution string.")
        updateNetworkPreview("""
        Recording checklist:
        1. Show the exact hosted TileJSON URL.
        2. Tap Load remote TileJSON.
        3. Keep this overlay visible so the remote response body and parsed attribution are visible.
        4. Open the map attribution menu.
        5. Tap the OpenStreetMap item.
        6. Confirm PocMapboxHelper opens with pocmapbox://opened?proof=mapbox-ios.
        """)
    }

    @objc
    private func useMaliciousPreset() {
        prefill(urlString: ExampleURL.malicious)
    }

    @objc
    private func useBenignPreset() {
        prefill(urlString: ExampleURL.benign)
    }

    @objc
    private func loadTapped() {
        view.endEditing(true)

        guard let text = urlField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              let url = URL(string: text),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https" else {
            updateStatus("Invalid URL. Use a full http:// or https:// TileJSON URL.")
            return
        }

        loadRemoteTileJSON(from: url)
    }

    private func prefill(urlString: String) {
        urlField.text = urlString
    }

    private func loadRemoteTileJSON(from url: URL) {
        fetchTileJSONPreview(from: url)

        guard mapLoaded else {
            pendingTileJSONURL = url
            updateStatus("Map not loaded yet. Queued remote TileJSON and waiting for base map.")
            return
        }

        do {
            if mapView.mapboxMap.layerExists(withId: layerId) {
                try mapView.mapboxMap.removeLayer(withId: layerId)
            }
            if mapView.mapboxMap.sourceExists(withId: sourceId) {
                try mapView.mapboxMap.removeSource(withId: sourceId)
            }

            var rasterSource = RasterSource(id: sourceId)
            rasterSource.url = url.absoluteString
            rasterSource.tileSize = 256

            var rasterLayer = RasterLayer(id: layerId, source: sourceId)
            rasterLayer.rasterOpacity = .constant(0.9)

            try mapView.mapboxMap.addSource(rasterSource)
            try mapView.mapboxMap.addLayer(rasterLayer)

            updateStatus("""
            Remote TileJSON added. Next step: tap the attribution info button, then tap the OpenStreetMap item.
            This app does not install a custom AttributionURLOpener.
            """)
        } catch {
            updateStatus("Failed to apply remote TileJSON source: \(error)")
        }
    }

    private func fetchTileJSONPreview(from url: URL) {
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 20

        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            guard let self else { return }

            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1

            if let error {
                DispatchQueue.main.async {
                    self.updateNetworkPreview("""
                    Fetch failed for \(url.absoluteString)
                    Error: \(error.localizedDescription)
                    """)
                }
                return
            }

            let rawBody = data.flatMap { String(data: $0, encoding: .utf8) } ?? "<non-UTF8 response>"
            let attribution = data.flatMap { self.extractAttribution(from: $0) } ?? "<missing attribution>"

            DispatchQueue.main.async {
                self.updateNetworkPreview("""
                Fetched: \(url.absoluteString)
                HTTP status: \(statusCode)
                Parsed attribution: \(attribution)

                Raw response:
                \(rawBody)
                """)
            }
        }.resume()
    }

    private func extractAttribution(from data: Data) -> String? {
        if let decoded = try? JSONDecoder().decode(TileJSONDocument.self, from: data) {
            return decoded.attribution
        }

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        return json["attribution"] as? String
    }

    private func maybeAutorunFromEnvironment() {
        guard didAttemptAutorun == false else { return }
        didAttemptAutorun = true

        let environment = ProcessInfo.processInfo.environment
        let shouldAutorun = environment["POC_AUTORUN"] == "1"

        if let tileJSONURL = environment["POC_TILEJSON_URL"], tileJSONURL.isEmpty == false {
            prefill(urlString: tileJSONURL)
            if shouldAutorun, let url = URL(string: tileJSONURL) {
                loadRemoteTileJSON(from: url)
            }
        }
    }

    private func updateStatus(_ text: String) {
        statusLabel.text = text
        statusLabel.accessibilityValue = text
    }

    private func updateNetworkPreview(_ text: String) {
        networkTextView.text = text
        networkTextView.accessibilityValue = text
    }
}
