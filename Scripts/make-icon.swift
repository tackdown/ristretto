// Dessine l'icône de Ristretto en PNG 1024×1024, entièrement à la main
// (aucun symbole système, pour rester libre de droits).
// Usage : swift Scripts/make-icon.swift <sortie.png>
import AppKit

let size: CGFloat = 1024
let output = CommandLine.arguments.dropFirst().first ?? "icon.png"

let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
    NSColor(red: r / 255, green: g / 255, blue: b / 255, alpha: a)
}

let cream = rgb(255, 245, 230)
let creamShade = rgb(236, 220, 200)
let coffee = rgb(74, 38, 20)

// MARK: Fond — gabarit macOS : carré arrondi de 824 px centré, rayon ≈ 185

let inset: CGFloat = 100
let tile = NSRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
let tilePath = NSBezierPath(roundedRect: tile, xRadius: 185, yRadius: 185)

NSGraphicsContext.saveGraphicsState()
let tileShadow = NSShadow()
tileShadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
tileShadow.shadowBlurRadius = 24
tileShadow.shadowOffset = NSSize(width: 0, height: -10)
tileShadow.set()
rgb(60, 32, 20).setFill()
tilePath.fill()
NSGraphicsContext.restoreGraphicsState()

NSGradient(colors: [rgb(52, 26, 15), rgb(115, 66, 38), rgb(199, 140, 87)],
           atLocations: [0, 0.62, 1], colorSpace: .deviceRGB)!
    .draw(in: tilePath, angle: 90)

// MARK: Tasse (coordonnées AppKit : y vers le haut)

let dx: CGFloat = -28  // recentre l'ensemble tasse + anse
let dy: CGFloat = -36

func translated(_ path: NSBezierPath) -> NSBezierPath {
    path.transform(using: AffineTransform(translationByX: dx, byY: dy))
    return path
}

NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.3)
shadow.shadowBlurRadius = 18
shadow.shadowOffset = NSSize(width: 0, height: -8)
shadow.set()

// Soucoupe
creamShade.setFill()
translated(NSBezierPath(ovalIn: NSRect(x: 250, y: 262, width: 540, height: 86))).fill()

// Anse : anneau dessiné avant le corps, qui en masque la moitié gauche
let handle = translated(NSBezierPath(ovalIn: NSRect(x: 618, y: 420, width: 170, height: 150)))
handle.lineWidth = 42
cream.setStroke()
handle.stroke()

// Corps de la tasse
let body = NSBezierPath()
body.move(to: NSPoint(x: 300, y: 610))
body.line(to: NSPoint(x: 740, y: 610))
body.curve(to: NSPoint(x: 616, y: 318), controlPoint1: NSPoint(x: 740, y: 440), controlPoint2: NSPoint(x: 690, y: 330))
body.line(to: NSPoint(x: 424, y: 318))
body.curve(to: NSPoint(x: 300, y: 610), controlPoint1: NSPoint(x: 350, y: 330), controlPoint2: NSPoint(x: 300, y: 440))
body.close()
cream.setFill()
translated(body).fill()

// Bord supérieur
translated(NSBezierPath(ovalIn: NSRect(x: 300, y: 574, width: 440, height: 72))).fill()
NSGraphicsContext.restoreGraphicsState()

// Café
coffee.setFill()
translated(NSBezierPath(ovalIn: NSRect(x: 326, y: 586, width: 388, height: 48))).fill()

// MARK: Vapeur

for x: CGFloat in [440, 520, 600] {
    let steam = NSBezierPath()
    steam.move(to: NSPoint(x: x, y: 676))
    steam.curve(to: NSPoint(x: x, y: 752), controlPoint1: NSPoint(x: x - 28, y: 700), controlPoint2: NSPoint(x: x + 28, y: 728))
    steam.curve(to: NSPoint(x: x, y: 828), controlPoint1: NSPoint(x: x - 28, y: 776), controlPoint2: NSPoint(x: x + 28, y: 804))
    steam.lineWidth = 30
    steam.lineCapStyle = .round
    cream.withAlphaComponent(0.85).setStroke()
    translated(steam).stroke()
}

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: output))
print("✓ \(output)")
