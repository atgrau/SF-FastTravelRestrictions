// Optional SFSE companion of Fast Travel Restrictions.
//
// In Simulation mode the star map can still land the ship directly on a planet that
// it is not orbiting, and the script can only charge for it afterwards. This plugin
// refuses that landing before it starts, with a message in the star map.
//
// It also refuses to leave for orbit with the star map from outside a flying ship. The
// game uses one permission for this and for fast travel on foot, so the script cannot
// block one without the other when fast travel on foot is always allowed.
//
// And it refuses to set a course that the game would only refuse later, when the travel
// is confirmed, because far travel or the grav jump is disabled.
//
// The mode is not read from the mod: its script disables far travel, and that is what
// is checked here. With far travel enabled the plugin never changes anything.

#include "sfse_api.h"

#include <Windows.h>
#include <ShlObj.h>

#include <intrin.h>

#include <cstring>
#include <filesystem>
#include <format>
#include <fstream>
#include <limits>
#include <mutex>
#include <string>
#include <vector>

namespace
{
    constexpr const char* version = "1.2.0";

    // Decides if the star map can travel to a body. If not, fills in the reason shown to the player.
    using CanTravel = bool (*)(uint32_t body, bool ignoreDocked, bool landing, void* reason);
    using PlayerShip = void* (*)(void* player, bool);
    using IsPlayerShip = bool (*)(void* ship);
    using InSpace = bool (*)(void* reference, bool);
    using CurrentBody = uint32_t* (*)(uint32_t* out);
    using OrbitedBody = uint32_t* (*)(uint32_t* out);
    using SystemOf = uint32_t* (*)(uint32_t* out, uint32_t body);
    using SetText = void (*)(void* text, const char* value, size_t size);
    using ControlsEnabled = bool (*)();

    struct Game
    {
        CanTravel canTravel;
        void** player;
        PlayerShip playerShip;
        IsPlayerShip isPlayerShip;
        InSpace inSpace;
        CurrentBody currentBody;
        OrbitedBody orbitedBody;
        SystemOf systemOf;
        SetText setText;
        ControlsEnabled farTravelEnabled;
        ControlsEnabled gravJumpEnabled;
        // The game's own messages, already translated
        const char** farTravelDisabledText;
        const char** gravJumpDisabledText;
        // Where the star map continues after asking if it can set a course
        uint8_t* afterCourseCall;
        const char** language;
        std::vector<uint8_t*> calls;
    } game;

    std::ofstream logFile;
    std::mutex logMutex;

    void log(const std::string& line)
    {
        const std::scoped_lock lock(logMutex);
        if (logFile)
            logFile << line << std::endl;
    }

    struct Section
    {
        uint8_t* begin;
        uint8_t* end;
    };

    Section section(uint8_t* base, const char* name)
    {
        const auto* dos = reinterpret_cast<const IMAGE_DOS_HEADER*>(base);
        const auto* nt = reinterpret_cast<const IMAGE_NT_HEADERS64*>(base + dos->e_lfanew);
        const auto* header = IMAGE_FIRST_SECTION(nt);
        for (int i = 0; i < nt->FileHeader.NumberOfSections; i++, header++)
        {
            if (std::strncmp(reinterpret_cast<const char*>(header->Name), name, IMAGE_SIZEOF_SHORT_NAME) == 0)
                return { base + header->VirtualAddress, base + header->VirtualAddress + header->Misc.VirtualSize };
        }
        return {};
    }

    constexpr int xx = -1;

    bool matches(const uint8_t* code, const std::vector<int>& bytes)
    {
        for (size_t i = 0; i < bytes.size(); i++)
        {
            if (bytes[i] != xx && code[i] != bytes[i])
                return false;
        }
        return true;
    }

    // Null unless there is exactly one
    uint8_t* findOnly(const Section& where, const std::vector<int>& bytes)
    {
        uint8_t* found{};
        if (!where.begin)
            return nullptr;
        for (auto* at = where.begin; at + bytes.size() <= where.end; at++)
        {
            if (!matches(at, bytes))
                continue;
            if (found)
                return nullptr;
            found = at;
        }
        return found;
    }

    // Address that an instruction refers to, when its last 4 bytes are the distance
    template <class T>
    T target(const uint8_t* distanceAt)
    {
        int32_t distance;
        std::memcpy(&distance, distanceAt, sizeof(distance));
        return reinterpret_cast<T>(const_cast<uint8_t*>(distanceAt) + 4 + distance);
    }

    // Returns what is missing, or an empty string
    std::string resolve(uint8_t* base)
    {
        const auto text = section(base, ".text");
        const auto rdata = section(base, ".rdata");
        const auto data = section(base, ".data");

        auto* can = findOnly(text, { 0x48, 0x89, 0x5C, 0x24, 0x08, 0x48, 0x89, 0x74, 0x24, 0x18, 0x48, 0x89, 0x7C, 0x24, 0x20,
            0x88, 0x54, 0x24, 0x10, 0x55, 0x41, 0x54, 0x41, 0x55, 0x41, 0x56, 0x41, 0x57, 0x48, 0x8B, 0xEC, 0x48, 0x83, 0xEC, 0x70,
            0x4D, 0x8B, 0xF1, 0x45, 0x0F, 0xB6, 0xE0, 0x8B, 0xF9 });
        if (!can)
            return "the star map function was not found";

        // Everything else that is needed is used by that function
        if (!matches(can + 0x6B, { 0x49, 0x8B, 0xCE, 0xE8 }))
            return "the star map function is not the expected one (text)";
        if (!matches(can + 0xFC, { 0x48, 0x8B, 0x0D, xx, xx, xx, xx, 0x48, 0x85, 0xC9, 0x74, 0x7B, 0xB2, 0x01, 0xE8, xx, xx, xx, xx,
                0x4C, 0x8B, 0xF8, 0x48, 0x85, 0xC0, 0x74, 0x6C, 0x48, 0x8B, 0xC8, 0xE8, xx, xx, xx, xx, 0x84, 0xC0, 0x74, 0x60,
                0x33, 0xD2, 0x49, 0x8B, 0xCF, 0xE8 }))
            return "the star map function is not the expected one (ship)";
        if (!matches(can + 0x1BF, { 0x48, 0x8D, 0x4D, 0xC8, 0xE8, xx, xx, xx, xx, 0x8B, 0x10,
                0x48, 0x8D, 0x4D, 0xD0, 0xE8 }))
            return "the star map function is not the expected one (body)";

        game.canTravel = reinterpret_cast<CanTravel>(can);
        game.setText = target<SetText>(can + 0x6F);
        game.player = target<void**>(can + 0xFF);
        game.playerShip = target<PlayerShip>(can + 0x10B);
        game.isPlayerShip = target<IsPlayerShip>(can + 0x11B);
        game.inSpace = target<InSpace>(can + 0x129);
        game.currentBody = target<CurrentBody>(can + 0x1C4);
        game.systemOf = target<SystemOf>(can + 0x1CF);

        // The landing screen compares the selected planet or moon with the result of this one
        game.orbitedBody = reinterpret_cast<OrbitedBody>(findOnly(text, { 0x48, 0x89, 0x5C, 0x24, 0x20, 0x55, 0x56, 0x57, 0x48, 0x83, 0xEC, 0x30,
            0x48, 0x8B, 0xF1, 0xC7, 0x01, 0x00, 0x00, 0x00, 0x00, 0x4C, 0x8B, 0x05, xx, xx, xx, xx, 0x49, 0x8B, 0x80, 0x98, 0x00, 0x00, 0x00,
            0x48, 0x85, 0xC0, 0x74, 0x10, 0x80, 0x78, 0x2E, 0x41 }));
        if (!game.orbitedBody)
            return "the orbit function was not found";

        // Papyrus Game.IsFarTravelControlsEnabled
        game.farTravelEnabled = reinterpret_cast<ControlsEnabled>(
            findOnly(text, { 0x48, 0x8B, 0x0D, xx, xx, xx, xx, 0xBA, 0x00, 0x80, 0x00, 0x00, 0xE9 }));
        if (!game.farTravelEnabled)
            return "the far travel function was not found";

        // Papyrus Game.IsGravJumpControlsEnabled
        game.gravJumpEnabled = reinterpret_cast<ControlsEnabled>(
            findOnly(text, { 0x48, 0x8B, 0x0D, xx, xx, xx, xx, 0xBA, 0x00, 0x40, 0x00, 0x00, 0xE9 }));
        if (!game.gravJumpEnabled)
            return "the grav jump function was not found";

        // The star map chooses between both messages when the travel is confirmed
        const auto* messages = findOnly(text, { 0x48, 0x8B, 0x15, xx, xx, xx, xx, 0x3B, 0xFB, 0x48, 0x0F, 0x45, 0x15, xx, xx, xx, xx, 0x45, 0x33, 0xC0 });
        if (!messages)
            return "the star map messages were not found";
        game.farTravelDisabledText = target<const char**>(messages + 3);
        game.gravJumpDisabledText = target<const char**>(messages + 13);

        // call canTravel; cmp [r14+1280h], r13d; jne set; test al, al; jne set; lea rcx, reason
        auto* course = findOnly(text, { 0x33, 0xD2, 0x8B, 0xCF, 0xE8, xx, xx, xx, xx, 0x45, 0x39, 0xAE, 0x80, 0x12, 0x00, 0x00,
            0x75, 0x1F, 0x84, 0xC0, 0x75, 0x1B, 0x48, 0x8D, 0x4C, 0x24, 0x60 });
        if (!course || target<uint8_t*>(course + 5) != can)
            return "the star map course function was not found";
        game.afterCourseCall = course + 9;

        for (auto* at = text.begin; at + 5 <= text.end; at++)
        {
            if (*at == 0xE8 && target<uint8_t*>(at + 1) == can)
                game.calls.push_back(at);
        }
        if (game.calls.empty())
            return "nothing calls the star map function";

        // Setting: value, (8 bytes), name. Without it the message is in English.
        constexpr char name[] = "\0sLanguage:General";
        const std::vector<int> nameBytes(name, name + sizeof(name));
        if (const auto* found = findOnly(rdata, nameBytes))
        {
            const auto wanted = reinterpret_cast<uintptr_t>(found + 1);
            for (auto* at = data.begin + 0x10; at + 8 <= data.end; at += 8)
            {
                if (*reinterpret_cast<uintptr_t*>(at) == wanted)
                {
                    game.language = reinterpret_cast<const char**>(at - 0x10);
                    break;
                }
            }
        }
        return {};
    }

    std::string_view gameLanguage()
    {
        return game.language && *game.language ? *game.language : "en";
    }

    const char* takeOffMessage()
    {
        const auto language = gameLanguage();
        if (language.starts_with("es"))
            return "Primero debes despegar con tu nave";
        if (language.starts_with("fr"))
            return "Vous devez d'abord décoller avec votre vaisseau";
        if (language.starts_with("de"))
            return "Du musst zuerst mit deinem Schiff starten";
        if (language.starts_with("it"))
            return "Devi prima decollare con la tua nave";
        return "You must take off with your ship first";
    }

    const char* undockMessage()
    {
        const auto language = gameLanguage();
        if (language.starts_with("es"))
            return "Primero debes desatracar con tu nave";
        if (language.starts_with("fr"))
            return "Vous devez d'abord désamarrer votre vaisseau";
        if (language.starts_with("de"))
            return "Du musst zuerst mit deinem Schiff abdocken";
        if (language.starts_with("it"))
            return "Devi prima sganciare la tua nave";
        return "You must undock your ship first";
    }

    const char* orbitMessage()
    {
        const auto language = gameLanguage();
        if (language.starts_with("es"))
            return "Debes estar en la órbita de este planeta para aterrizar";
        if (language.starts_with("fr"))
            return "Vous devez être en orbite autour de cette planète pour atterrir";
        if (language.starts_with("de"))
            return "Du musst dich im Orbit dieses Planeten befinden, um zu landen";
        if (language.starts_with("it"))
            return "Devi essere in orbita attorno a questo pianeta per atterrare";
        return "You must be in orbit of this planet to land";
    }

    const char* cruiseMessage()
    {
        const auto language = gameLanguage();
        if (language.starts_with("es"))
            return "Usa el modo crucero para llegar a este destino";
        if (language.starts_with("fr"))
            return "Utilisez le mode croisière pour rejoindre cette destination";
        if (language.starts_with("de"))
            return "Nutze den Reisemodus, um dieses Ziel zu erreichen";
        if (language.starts_with("it"))
            return "Usa la modalità crociera per raggiungere questa destinazione";
        return "Use cruise mode to reach this destination";
    }

    struct State
    {
        bool flying;
        bool station;
        bool farTravel;
        bool gravJump;
        uint32_t orbited;
        uint32_t current;
        uint32_t fromSystem;
        uint32_t toSystem;
        bool failed;
    };

    // No C++ objects here: __try does not allow them
    State readState(uint32_t body)
    {
        State state{ false, false, true, true, 0, 0, 0, 0, false };
        __try
        {
            void* player = *game.player;
            void* ship = player ? game.playerShip(player, true) : nullptr;
            state.flying = ship && game.isPlayerShip(ship) && game.inSpace(ship, false);
            // In space but not in the player's ship: a station, or another ship
            state.station = !state.flying && player && (game.inSpace(player, false) || (ship && game.inSpace(ship, false)));
            state.farTravel = game.farTravelEnabled();
            state.gravJump = game.gravJumpEnabled();
            if (state.flying)
                game.orbitedBody(&state.orbited);
            if (player)
                game.currentBody(&state.current);
            const uint32_t from = state.orbited != 0 ? state.orbited : state.current;
            if (body != 0 && from != 0)
            {
                game.systemOf(&state.fromSystem, from);
                game.systemOf(&state.toSystem, body);
            }
        }
        __except (EXCEPTION_EXECUTE_HANDLER)
        {
            state.failed = true;
        }
        return state;
    }

    // Added to a refusal so that the star map obeys it: see installCourse
    constexpr uint32_t alwaysRefuse = 0x100;

    // The game only reads the lowest byte, as a bool
    uint32_t canTravel(uint32_t body, bool ignoreDocked, bool landing, void* reason)
    {
        const bool settingCourse = _ReturnAddress() == game.afterCourseCall;
        const bool answer = game.canTravel(body, ignoreDocked, landing, reason);
        const auto state = readState(body);

        // Without a known orbit nothing is refused: the script still charges for the trip
        const bool restricted = reason && !state.failed && !state.farTravel;
        const bool notOrbiting = restricted && landing && state.flying && state.orbited != 0 && state.orbited != body;
        // Without a body it is not the player choosing in the star map
        const bool notUndocked = restricted && state.station && body != 0;
        // Landing on the current planet is fast travel on foot: up to the script
        const bool notTakenOff = restricted && !state.flying && !state.station && body != 0 && (!landing || (state.current != 0 && state.current != body));
        // Same rule as the game when the travel is confirmed: far travel is enough for any
        // destination, and the grav jump only for another system
        const bool knownSystems = state.fromSystem != 0 && state.toSystem != 0;
        const bool sameSystem = state.fromSystem == state.toSystem;
        const bool here = body == (state.orbited != 0 ? state.orbited : state.current);
        const bool notAllowed = restricted && settingCourse && knownSystems && !here && (sameSystem || !state.gravJump);
        const bool refuse = notOrbiting || notUndocked || notTakenOff || notAllowed;
        // With the grav jump also disabled it may be a quest, and cruise mode may not work either
        const bool canCruise = sameSystem && state.flying && state.gravJump;
        // If the game already refuses, its own reason is kept, except in a station: it does not say what to do
        if (refuse && (answer || notUndocked))
        {
            const char* message = notOrbiting ? orbitMessage()
                : notUndocked                 ? undockMessage()
                : notTakenOff                 ? takeOffMessage()
                : canCruise                   ? cruiseMessage()
                                              : *(sameSystem ? game.farTravelDisabledText : game.gravJumpDisabledText);
            game.setText(reason, message ? message : "", 0);
        }

        // The star map asks again and again: only changes are logged
        const auto line = std::format("{} body {:08X} (system {:08X}), orbiting {:08X}, at {:08X} (system {:08X}), flying {}, station {}, far travel {}, grav jump {}, game says {} -> {}{}",
            landing ? "Land" : settingCourse ? "Course" : "Travel",
            body, state.toSystem, state.orbited, state.current, state.fromSystem, state.flying, state.station, state.farTravel, state.gravJump, answer, refuse ? "REFUSED" : "unchanged", state.failed ? " (error)" : "");
        static std::mutex mutex;
        static std::string last;
        const std::scoped_lock lock(mutex);
        if (line != last)
        {
            log(line);
            last = line;
        }
        if (refuse)
            return settingCourse ? alwaysRefuse : 0;
        return answer ? 1 : 0;
    }

    bool writeDistance(uint8_t* call, const uint8_t* to)
    {
        const auto distance = static_cast<int32_t>(to - (call + 5));
        DWORD protection{};
        if (!VirtualProtect(call + 1, sizeof(distance), PAGE_EXECUTE_READWRITE, &protection))
            return false;
        std::memcpy(call + 1, &distance, sizeof(distance));
        VirtualProtect(call + 1, sizeof(distance), protection, &protection);
        FlushInstructionCache(GetCurrentProcess(), call, 5);
        return true;
    }

    // With a course already set, the star map ignores the answer and changes the destination.
    // This makes it obey the refusals of this plugin, and nothing else changes.
    bool installCourse(uint8_t* stub)
    {
        auto* after = game.afterCourseCall;
        uint8_t code[] = {
            0x0F, 0xBA, 0xE0, 0x08,                    // bt eax, 8 (alwaysRefuse)
            0x0F, 0x82, 0, 0, 0, 0,                    // jc show the reason
            0x45, 0x39, 0xAE, 0x80, 0x12, 0x00, 0x00,  // cmp [r14+1280h], r13d (replaced instruction)
            0x0F, 0x85, 0, 0, 0, 0,                    // jne set the course (replaced instruction)
            0xE9, 0, 0, 0, 0                           // jmp test al, al
        };
        const auto jumpTo = [&](size_t distanceAt, const uint8_t* to) {
            const auto distance = static_cast<int32_t>(to - (stub + distanceAt + 4));
            std::memcpy(code + distanceAt, &distance, sizeof(distance));
        };
        jumpTo(6, after + 13);
        jumpTo(19, after + 9 + 0x1F);
        jumpTo(24, after + 9);
        std::memcpy(stub, code, sizeof(code));
        FlushInstructionCache(GetCurrentProcess(), stub, sizeof(code));

        uint8_t jump[9] = { 0xE9, 0, 0, 0, 0, 0x90, 0x90, 0x90, 0x90 };
        const auto distance = static_cast<int32_t>(stub - (after + 5));
        std::memcpy(jump + 1, &distance, sizeof(distance));
        DWORD protection{};
        if (!VirtualProtect(after, sizeof(jump), PAGE_EXECUTE_READWRITE, &protection))
            return false;
        std::memcpy(after, jump, sizeof(jump));
        VirtualProtect(after, sizeof(jump), protection, &protection);
        FlushInstructionCache(GetCurrentProcess(), after, sizeof(jump));
        return true;
    }

    std::string install(const SFSEInterface* sfse)
    {
        // jmp qword ptr [rip+0], followed by the address
        constexpr uint8_t jump[] = { 0xFF, 0x25, 0x00, 0x00, 0x00, 0x00 };
        const auto destination = &canTravel;
        constexpr size_t courseSize = 32;

        const auto* trampoline = static_cast<SFSETrampolineInterface*>(sfse->QueryInterface(sfse::interfaceTrampoline));
        auto* stub = trampoline ? static_cast<uint8_t*>(trampoline->AllocateFromBranchPool(sfse->GetPluginHandle(), sizeof(jump) + sizeof(destination) + courseSize)) : nullptr;
        if (!stub)
            return "SFSE did not provide memory for the hook";

        for (const auto* call : game.calls)
        {
            const auto distance = stub - (call + 5);
            if (distance < std::numeric_limits<int32_t>::min() || distance > std::numeric_limits<int32_t>::max())
                return "the memory given by SFSE is too far from the game";
        }

        std::memcpy(stub, jump, sizeof(jump));
        std::memcpy(stub + sizeof(jump), &destination, sizeof(destination));
        FlushInstructionCache(GetCurrentProcess(), stub, sizeof(jump) + sizeof(destination));

        for (size_t i = 0; i < game.calls.size(); i++)
        {
            if (writeDistance(game.calls[i], stub))
                continue;
            while (i-- > 0)
                writeDistance(game.calls[i], reinterpret_cast<uint8_t*>(game.canTravel));
            return "the game memory could not be written";
        }

        // Without this only the first destination is refused
        if (!installCourse(stub + sizeof(jump) + sizeof(destination)))
            log("The star map course function could not be changed");
        return {};
    }

    void openLog()
    {
        PWSTR documents{};
        if (SUCCEEDED(SHGetKnownFolderPath(FOLDERID_Documents, KF_FLAG_DEFAULT, nullptr, &documents)))
        {
            const auto folder = std::filesystem::path(documents) / L"My Games" / L"Starfield" / L"SFSE" / L"Logs";
            std::error_code ignored;
            std::filesystem::create_directories(folder, ignored);
            logFile.open(folder / L"FastTravelRestrictions.log", std::ios::trunc);
        }
        CoTaskMemFree(documents);
    }
}

extern "C" __declspec(dllexport) SFSEPluginVersionData SFSEPlugin_Version = {
    .dataVersion = 1,
    .pluginVersion = 1,
    .name = "FastTravelRestrictions",
    .author = "Artioner",
    // Nothing is hardcoded: every address is searched for, and without them nothing is changed
    .addressIndependence = sfse::addressLibraryV2,
    .structureIndependence = sfse::layout_1_14_70,
    .compatibleVersions = { sfse::packVersion(1, 16, 244) },
};

extern "C" __declspec(dllexport) bool SFSEPlugin_Load(const SFSEInterface* sfse)
{
    try
    {
        openLog();
        const auto runtime = sfse->runtimeVersion;
        log(std::format("Fast Travel Restrictions plugin {} - game {}.{}.{}", version, runtime >> 24, (runtime >> 16) & 0xFF, (runtime >> 4) & 0xFFF));

        auto problem = resolve(reinterpret_cast<uint8_t*>(GetModuleHandleW(nullptr)));
        if (problem.empty())
            problem = install(sfse);
        log(problem.empty() ? std::format("Active, {} calls redirected, language {}", game.calls.size(), game.language ? "found" : "not found")
                            : "NOT active: " + problem);
    }
    catch (const std::exception& failure)
    {
        log(std::format("Error while starting: {}", failure.what()));
    }
    return true;
}
