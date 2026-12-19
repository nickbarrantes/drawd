import PencilKit
import UIKit

/// White paper, the live ink on it, the pictures around the ink, and the desk around the page.
/// It keeps its place on the page when its size changes.
final class PageCanvasView: UIView {
    /// The pictures, bottom to top. The live ink is between `below` and `above`.
    enum Slot: Int {
        case under, onionSkin, below, above, film
    }

    let ink = InkCanvasView()
    var onTouchWhilePlaying: () -> Void = {}
    private var pictures: [Slot: PictureCanvasView] = [:]
    private let paper = UIView()
    private let desk = DeskView()

    private(set) var viewport: CanvasViewport
    private var placedSize = CGSize.zero

    var pageSize: CGSize {
        didSet {
            guard pageSize != oldValue else { return }
            viewport = .fitting(pageSize)
            place()
        }
    }

    init(pageSize: CGSize) {
        self.pageSize = pageSize
        viewport = .fitting(pageSize)
        super.init(frame: .zero)
        clipsToBounds = true

        paper.backgroundColor = .white
        paper.isUserInteractionEnabled = false

        // Paper is always white, so PencilKit must not turn dark ink light in dark mode.
        ink.overrideUserInterfaceStyle = .light
        ink.backgroundColor = .clear
        ink.isOpaque = false
        ink.showsHorizontalScrollIndicator = false
        ink.showsVerticalScrollIndicator = false
        ink.contentInsetAdjustmentBehavior = .never
        ink.panGestureRecognizer.minimumNumberOfTouches = 2
        ink.accessibilityIdentifier = "page"
        ink.accessibilityLabel = String(localized: "Page")
        // PencilKit makes an element for every stroke, in the wrong place when the page is zoomed:
        // over the toolbar. So the page is one element, and a touch on it draws.
        ink.isAccessibilityElement = true
        ink.accessibilityTraits = .allowsDirectInteraction

        desk.isUserInteractionEnabled = false
        [paper, ink, desk].forEach(addSubview)

        let fit = UITapGestureRecognizer(target: self, action: #selector(fitPage))
        fit.numberOfTouchesRequired = 2
        fit.numberOfTapsRequired = 2
        addGestureRecognizer(fit)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.size != placedSize else { return }
        place()
    }

    /// Shows a drawing that takes no ink. Nil removes it: each canvas costs memory, and most
    /// books need one or two.
    func show(_ drawing: PKDrawing?, in slot: Slot) {
        guard let drawing else {
            pictures.removeValue(forKey: slot)?.removeFromSuperview()
            return
        }
        let picture = pictures[slot] ?? addPicture(slot)
        picture.drawing = drawing.unrelated
    }

    private func addPicture(_ slot: Slot) -> PictureCanvasView {
        let picture = PictureCanvasView()
        pictures[slot] = picture
        let higher = pictures.filter { $0.key.rawValue > slot.rawValue }.min { $0.key.rawValue < $1.key.rawValue }?.value
        switch slot {
        case .under, .onionSkin, .below: insertSubview(picture, belowSubview: higher.map { isUnderInk($0) ? $0 : ink } ?? ink)
        case .above: insertSubview(picture, aboveSubview: ink)
        case .film:
            insertSubview(picture, belowSubview: desk)
            picture.backgroundColor = .white
            picture.isOpaque = true
        }
        if slot == .onionSkin { picture.alpha = 0.35 }
        picture.follow(ink)
        return picture
    }

    private func isUnderInk(_ view: UIView) -> Bool {
        guard let place = subviews.firstIndex(of: view), let inkPlace = subviews.firstIndex(of: ink) else { return false }
        return place < inkPlace
    }

    /// The film takes every touch while it plays.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        pictures[.film] != nil && bounds.contains(point) ? self : super.hitTest(point, with: event)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if pictures[.film] != nil { onTouchWhilePlaying() }
    }

    @objc func fitPage() {
        viewport = .fitting(pageSize)
        UIView.animate(withDuration: 0.25) { self.place() }
    }

    /// Call this when the ink scrolls or zooms. Only a person changes the viewport. A change of
    /// size also scrolls the ink, and must not.
    func inkMoved() {
        if ink.isTracking || ink.isDragging || ink.isDecelerating || ink.isZooming || ink.isZoomBouncing {
            viewport = .read(scale: ink.zoomScale, offset: ink.contentOffset, page: pageSize, in: bounds.size)
            centerSmallPage()
        }
        placePaper()
    }

    private func place() {
        guard bounds.width > 0, bounds.height > 0 else { return }
        placedSize = bounds.size
        let placement = viewport.placement(page: pageSize, in: bounds.size)
        let fit = CanvasViewport.fitScale(page: pageSize, in: bounds.size)

        ink.frame = bounds
        desk.frame = bounds
        ink.minimumZoomScale = fit * CanvasViewport.zoomRange.lowerBound
        ink.maximumZoomScale = fit * CanvasViewport.zoomRange.upperBound
        ink.zoomScale = placement.scale
        ink.contentSize = placement.contentSize
        ink.contentInset = UIEdgeInsets(top: placement.inset.height, left: placement.inset.width,
                                        bottom: placement.inset.height, right: placement.inset.width)
        ink.contentOffset = placement.offset
        placePaper()
    }

    private func centerSmallPage() {
        let width = max((bounds.width - pageSize.width * ink.zoomScale) / 2, 0)
        let height = max((bounds.height - pageSize.height * ink.zoomScale) / 2, 0)
        ink.contentInset = UIEdgeInsets(top: height, left: width, bottom: height, right: width)
    }

    /// The frame of the page in this view.
    var paperFrame: CGRect {
        CGRect(x: -ink.contentOffset.x, y: -ink.contentOffset.y,
               width: pageSize.width * ink.zoomScale, height: pageSize.height * ink.zoomScale)
    }

    private func placePaper() {
        paper.frame = paperFrame
        desk.hole = paperFrame
        for picture in pictures.values { picture.follow(ink) }
    }
}

/// Covers everything except the page, so ink does not show past the edge of the paper. A cover
/// is cheaper than a mask, which would redraw the live ink off screen.
private final class DeskView: UIView {
    override class var layerClass: AnyClass { CAShapeLayer.self }

    var hole = CGRect.zero {
        didSet { if hole != oldValue { cut() } }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: DeskView, _) in view.cut() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    override func layoutSubviews() {
        super.layoutSubviews()
        cut()
    }

    private func cut() {
        guard let shape = layer as? CAShapeLayer else { return }
        let path = UIBezierPath(rect: bounds)
        path.append(UIBezierPath(rect: hole))
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        shape.fillRule = .evenOdd
        shape.path = path.cgPath
        shape.fillColor = UIColor.systemGray5.resolvedColor(with: traitCollection).cgColor
        CATransaction.commit()
    }
}
