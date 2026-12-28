#pragma once

#include <cstdint>

// The part of the SFSE plugin ABI that is used here (see sfse/PluginAPI.h in the SFSE sources)

struct SFSEInterface
{
    uint32_t sfseVersion;
    uint32_t runtimeVersion;
    uint32_t interfaceVersion;
    void* (*QueryInterface)(uint32_t id);
    uint32_t (*GetPluginHandle)();
    const void* (*GetPluginInfo)(const char* name);
};

struct SFSEMessage
{
    const char* sender;
    uint32_t type;
    uint32_t dataLen;
    void* data;
};

struct SFSEMessagingInterface
{
    uint32_t interfaceVersion;
    bool (*RegisterListener)(uint32_t listener, const char* sender, void (*handler)(SFSEMessage*));
    bool (*Dispatch)(uint32_t sender, uint32_t type, void* data, uint32_t dataLen, const char* receiver);
};

struct SFSETrampolineInterface
{
    uint32_t interfaceVersion;
    void* (*AllocateFromBranchPool)(uint32_t plugin, size_t size);
    void* (*AllocateFromLocalPool)(uint32_t plugin, size_t size);
};

struct SFSEPluginVersionData
{
    uint32_t dataVersion;
    uint32_t pluginVersion;
    char name[256];
    char author[256];
    uint32_t addressIndependence;
    uint32_t structureIndependence;
    uint32_t compatibleVersions[16];
    uint32_t seVersionRequired;
    uint32_t reservedNonBreaking;
    uint32_t reservedBreaking;
};
static_assert(sizeof(SFSEPluginVersionData) == 0x25C);

namespace sfse
{
    inline constexpr uint32_t interfaceMessaging = 1;
    inline constexpr uint32_t interfaceTrampoline = 2;

    inline constexpr uint32_t messagePostPostDataLoad = 3;

    inline constexpr uint32_t addressLibraryV2 = 1 << 2;
    inline constexpr uint32_t layout_1_14_70 = 1 << 3;

    constexpr uint32_t packVersion(uint32_t major, uint32_t minor, uint32_t build)
    {
        return (major << 24) | (minor << 16) | (build << 4);
    }
}
