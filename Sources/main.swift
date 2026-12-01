import AppKit

let arguments = CommandLine.arguments

if arguments.count == 2 && arguments[1] == "--self-check" {
    verifyChoreography()
    print("CatShift choreography OK")
    exit(EXIT_SUCCESS)
}

#if CATSHIFT_PREVIEW_TOOLS
if arguments.count == 3 {
    do {
        switch arguments[1] {
        case "--preview": try exportHandover(to: URL(fileURLWithPath: arguments[2]))
        case "--icon": try exportIcon(to: URL(fileURLWithPath: arguments[2]))
        default: throw PreviewExportError.unknownArgument
        }
        exit(EXIT_SUCCESS)
    } catch {
        FileHandle.standardError.write(Data("\(error)\n".utf8))
        exit(EXIT_FAILURE)
    }
}
#endif

MainActor.assumeIsolated { launchPet() }
