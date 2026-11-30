// Assemble une vidéo du studio : les images marketing/videos/raw/<nom>/f-00000.jpg… (30 par seconde) et audio.wav
// → un MP4 H.264 + AAC 1080 × 1920, accepté par TikTok, Instagram et YouTube. Aucun outil à installer (AVFoundation).
// Usage : swift marketing/assemble.swift marketing/videos/raw/<nom> marketing/videos/prout-box-<nom>.mp4
import AVFoundation
import AppKit
let args = CommandLine.arguments, dir = args[1], outURL = URL(fileURLWithPath: args[2]), W = 1080, H = 1920, fps: Int32 = 30
let files = try FileManager.default.contentsOfDirectory(atPath: dir).filter { $0.hasSuffix(".jpg") }.sorted()
try? FileManager.default.removeItem(at: outURL)
let writer = try AVAssetWriter(outputURL: outURL, fileType: .mp4)
let vIn = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: W, AVVideoHeightKey: H,
  AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 8_000_000, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel, AVVideoExpectedSourceFrameRateKey: 30, AVVideoMaxKeyFrameIntervalKey: 30]])
let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: vIn, sourcePixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB, kCVPixelBufferWidthKey as String: W, kCVPixelBufferHeightKey as String: H])
vIn.expectsMediaDataInRealTime = false; writer.add(vIn)
let aAsset = AVURLAsset(url: URL(fileURLWithPath: dir + "/audio.wav")), aReader = try AVAssetReader(asset: aAsset)
let aOut = AVAssetReaderTrackOutput(track: aAsset.tracks(withMediaType: .audio).first!, outputSettings: [AVFormatIDKey: kAudioFormatLinearPCM, AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false, AVLinearPCMIsNonInterleaved: false])
aReader.add(aOut)
let aIn = AVAssetWriterInput(mediaType: .audio, outputSettings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVNumberOfChannelsKey: 2, AVSampleRateKey: 48000, AVEncoderBitRateKey: 160_000])
aIn.expectsMediaDataInRealTime = false; writer.add(aIn)
guard writer.startWriting() else { print("échec au démarrage :", String(describing: writer.error)); exit(1) }
writer.startSession(atSourceTime: .zero); aReader.startReading()
var i = 0, audioDone = false, idle = 0
while (i < files.count || !audioDone) && writer.status == .writing {   // images et son en alternance, comme l'attend l'encodeur
  var worked = false
  if i < files.count && vIn.isReadyForMoreMediaData {
    var rect = CGRect(x: 0, y: 0, width: W, height: H); var pb: CVPixelBuffer?
    guard let img = NSImage(contentsOfFile: dir + "/" + files[i]), let cg = img.cgImage(forProposedRect: &rect, context: nil, hints: nil) else { print("image illisible :", files[i]); exit(1) }
    CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &pb); CVPixelBufferLockBaseAddress(pb!, [])
    let c = CGContext(data: CVPixelBufferGetBaseAddress(pb!), width: W, height: H, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(pb!), space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue)!
    c.draw(cg, in: CGRect(x: 0, y: 0, width: W, height: H)); CVPixelBufferUnlockBaseAddress(pb!, [])
    adaptor.append(pb!, withPresentationTime: CMTime(value: Int64(i), timescale: fps)); i += 1; worked = true
    if i == files.count { vIn.markAsFinished() }
  }
  if !audioDone && aIn.isReadyForMoreMediaData {
    if let s = aOut.copyNextSampleBuffer() { aIn.append(s) } else { aIn.markAsFinished(); audioDone = true }
    worked = true
  }
  if worked { idle = 0 } else { usleep(2000); idle += 1; if idle > 15000 { print("bloqué à l'image", i); exit(1) } }
}
let sem = DispatchSemaphore(value: 0); writer.finishWriting { sem.signal() }; sem.wait()
print(writer.status == .completed ? "✓" : "échec : \(String(describing: writer.error))", outURL.lastPathComponent, files.count, "images,", String(format: "%.1f s", Double(files.count) / Double(fps)))
