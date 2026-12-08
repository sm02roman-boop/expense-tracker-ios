import Foundation
import Compression

/// Minimal pure-Swift + Apple Compression framework ZIP archive reader & writer
/// for reading and writing XLSX spreadsheets without external dependencies.
public enum ZipArchive {
    public struct Entry {
        public let name: String
        public let data: Data

        public init(name: String, data: Data) {
            self.name = name
            self.data = data
        }
    }

    public static func createArchive(entries: [Entry]) -> Data {
        var archive = Data()
        var centralDirectory = Data()

        for entry in entries {
            let nameData = Data(entry.name.utf8)
            let crc = crc32(entry.data)
            let uncompressedSize = UInt32(entry.data.count)

            let compressedData = deflateRaw(entry.data)
            let useDeflate = compressedData != nil && (compressedData?.count ?? Int.max) < entry.data.count
            let payload = useDeflate ? compressedData! : entry.data
            let compressionMethod: UInt16 = useDeflate ? 8 : 0
            let compressedSize = UInt32(payload.count)

            let localHeaderOffset = UInt32(archive.count)

            // Local file header (30 bytes + name)
            archive.appendLE(UInt32(0x04034B50))
            archive.appendLE(UInt16(20)) // version needed
            archive.appendLE(UInt16(0x0800)) // UTF-8 flag
            archive.appendLE(compressionMethod)
            archive.appendLE(UInt16(0)) // mod time
            archive.appendLE(UInt16(0x5421)) // mod date
            archive.appendLE(crc)
            archive.appendLE(compressedSize)
            archive.appendLE(uncompressedSize)
            archive.appendLE(UInt16(nameData.count))
            archive.appendLE(UInt16(0)) // extra length
            archive.append(nameData)
            archive.append(payload)

            // Central directory file header (46 bytes + name)
            centralDirectory.appendLE(UInt32(0x02014B50))
            centralDirectory.appendLE(UInt16(20)) // version made by
            centralDirectory.appendLE(UInt16(20)) // version needed
            centralDirectory.appendLE(UInt16(0x0800)) // UTF-8 flag
            centralDirectory.appendLE(compressionMethod)
            centralDirectory.appendLE(UInt16(0))
            centralDirectory.appendLE(UInt16(0x5421))
            centralDirectory.appendLE(crc)
            centralDirectory.appendLE(compressedSize)
            centralDirectory.appendLE(uncompressedSize)
            centralDirectory.appendLE(UInt16(nameData.count))
            centralDirectory.appendLE(UInt16(0)) // extra length
            centralDirectory.appendLE(UInt16(0)) // comment length
            centralDirectory.appendLE(UInt16(0)) // disk number start
            centralDirectory.appendLE(UInt16(0)) // internal attrs
            centralDirectory.appendLE(UInt32(0)) // external attrs
            centralDirectory.appendLE(localHeaderOffset)
            centralDirectory.append(nameData)
        }

        let cdOffset = UInt32(archive.count)
        let cdSize = UInt32(centralDirectory.count)
        archive.append(centralDirectory)

        // End of central directory record (22 bytes)
        archive.appendLE(UInt32(0x06054B50))
        archive.appendLE(UInt16(0))
        archive.appendLE(UInt16(0))
        archive.appendLE(UInt16(entries.count))
        archive.appendLE(UInt16(entries.count))
        archive.appendLE(cdSize)
        archive.appendLE(cdOffset)
        archive.appendLE(UInt16(0))

        return archive
    }

    public static func readArchive(data: Data) -> [String: Data] {
        var result: [String: Data] = [:]
        // Locate End of Central Directory (signature 0x06054B50) from end
        guard data.count >= 22 else { return result }
        let searchStart = max(0, data.count - 65557)
        var eocdOffset: Int?
        var pos = data.count - 22
        while pos >= searchStart {
            if data.readUInt32LE(at: pos) == 0x06054B50 {
                eocdOffset = pos
                break
            }
            pos -= 1
        }
        guard let eocd = eocdOffset else { return result }

        let totalEntries = Int(data.readUInt16LE(at: eocd + 10))
        var cdPos = Int(data.readUInt32LE(at: eocd + 16))

        for _ in 0..<totalEntries {
            guard cdPos + 46 <= data.count, data.readUInt32LE(at: cdPos) == 0x02014B50 else { break }
            let method = data.readUInt16LE(at: cdPos + 10)
            let compressedSize = Int(data.readUInt32LE(at: cdPos + 20))
            let uncompressedSize = Int(data.readUInt32LE(at: cdPos + 24))
            let nameLen = Int(data.readUInt16LE(at: cdPos + 28))
            let extraLen = Int(data.readUInt16LE(at: cdPos + 30))
            let commentLen = Int(data.readUInt16LE(at: cdPos + 32))
            let localHeaderOffset = Int(data.readUInt32LE(at: cdPos + 42))

            guard cdPos + 46 + nameLen <= data.count else { break }
            let nameData = data.subdata(in: (cdPos + 46)..<(cdPos + 46 + nameLen))
            let name = String(data: nameData, encoding: .utf8) ?? ""
            cdPos += 46 + nameLen + extraLen + commentLen

            guard !name.hasSuffix("/"), localHeaderOffset + 30 <= data.count,
                  data.readUInt32LE(at: localHeaderOffset) == 0x04034B50 else {
                continue
            }

            let localNameLen = Int(data.readUInt16LE(at: localHeaderOffset + 26))
            let localExtraLen = Int(data.readUInt16LE(at: localHeaderOffset + 28))
            let dataStart = localHeaderOffset + 30 + localNameLen + localExtraLen
            let dataEnd = dataStart + compressedSize
            guard dataEnd <= data.count else { continue }
            let compressedSlice = data.subdata(in: dataStart..<dataEnd)

            if method == 0 {
                result[name] = compressedSlice
            } else if method == 8 {
                if let decompressed = inflateRaw(compressedSlice, expectedSize: max(uncompressedSize, compressedSize * 4)) {
                    result[name] = decompressed
                }
            }
        }

        return result
    }

    private static func deflateRaw(_ input: Data) -> Data? {
        guard !input.isEmpty else { return Data() }
        let destCapacity = max(input.count + 64, 512)
        var dest = Data(count: destCapacity)
        let compressedSize = input.withUnsafeBytes { srcPtr -> Int in
            guard let srcBase = srcPtr.baseAddress?.assumingMemoryBound(to: UInt8.self) else { return 0 }
            return dest.withUnsafeMutableBytes { dstPtr -> Int in
                guard let dstBase = dstPtr.baseAddress?.assumingMemoryBound(to: UInt8.self) else { return 0 }
                return compression_encode_buffer(dstBase, destCapacity, srcBase, input.count, nil, COMPRESSION_ZLIB)
            }
        }
        guard compressedSize > 0 else { return nil }
        dest.count = compressedSize
        return dest
    }

    private static func inflateRaw(_ input: Data, expectedSize: Int) -> Data? {
        guard !input.isEmpty else { return Data() }
        var capacity = max(expectedSize, 4096)
        for _ in 0..<5 {
            var dest = Data(count: capacity)
            let decodedSize = input.withUnsafeBytes { srcPtr -> Int in
                guard let srcBase = srcPtr.baseAddress?.assumingMemoryBound(to: UInt8.self) else { return 0 }
                return dest.withUnsafeMutableBytes { dstPtr -> Int in
                    guard let dstBase = dstPtr.baseAddress?.assumingMemoryBound(to: UInt8.self) else { return 0 }
                    return compression_decode_buffer(dstBase, capacity, srcBase, input.count, nil, COMPRESSION_ZLIB)
                }
            }
            if decodedSize > 0 && decodedSize < capacity {
                dest.count = decodedSize
                return dest
            }
            if decodedSize == 0 {
                return nil
            }
            capacity *= 4
        }
        return nil
    }

    private static let crcTable: [UInt32] = {
        (0..<256).map { i -> UInt32 in
            var c = UInt32(i)
            for _ in 0..<8 {
                c = (c & 1) != 0 ? (0xEDB88320 ^ (c >> 1)) : (c >> 1)
            }
            return c
        }
    }()

    private static func crc32(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFFFFFF
        for byte in data {
            let idx = Int((crc ^ UInt32(byte)) & 0xFF)
            crc = crcTable[idx] ^ (crc >> 8)
        }
        return crc ^ 0xFFFFFFFF
    }
}

private extension Data {
    mutating func appendLE(_ value: UInt16) {
        var le = value.littleEndian
        Swift.withUnsafeBytes(of: &le) { append(contentsOf: $0) }
    }

    mutating func appendLE(_ value: UInt32) {
        var le = value.littleEndian
        Swift.withUnsafeBytes(of: &le) { append(contentsOf: $0) }
    }

    func readUInt16LE(at offset: Int) -> UInt16 {
        UInt16(self[offset]) | (UInt16(self[offset + 1]) << 8)
    }

    func readUInt32LE(at offset: Int) -> UInt32 {
        UInt32(self[offset])
            | (UInt32(self[offset + 1]) << 8)
            | (UInt32(self[offset + 2]) << 16)
            | (UInt32(self[offset + 3]) << 24)
    }
}
