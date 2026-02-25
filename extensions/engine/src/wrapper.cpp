#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>

#include "bridge.hpp"

using namespace godot;

static Error from_errno(Error def) {
    return status_to_error(errno, def);
}

Error AI::load(std::shared_ptr<Geometry> geometry, const Dictionary& profile) {
    if (!geometry || !geometry->is_valid()) {
        return ERR_INVALID_PARAMETER;
    }

    String ai_name = "mcts";
    if (profile.has("AI")) {
        Variant ai_name_variant = profile["AI"];
        if (ai_name_variant.get_type() == Variant::STRING) {
            ai_name = ai_name_variant;
        }
    }

    void* handle = create_ai(geometry->_handle, ai_name.utf8().get_data());
    if (!handle) {
        return ERR_OUT_OF_MEMORY;
    }

    auto deleter = [](void* h) { if (h) destroy_ai(h); };
    std::unique_ptr<void, decltype(deleter)> new_ai(handle, deleter);

    Array keys = profile.keys();
    for (int i = 0; i < keys.size(); ++i) {
        String key = keys[i];
        if (key == "AI") {
            continue;
        }
        Variant value = profile[key];
        Variant::Type type = value.get_type();

        if (type == Variant::INT) {
            int64_t int64_value = value;

            if (int64_value >= 0 && int64_value <= UINT32_MAX) {
                uint32_t uint32_value = (uint32_t)int64_value;
                if (ai_set_param_u32(handle, key.utf8().get_data(), uint32_value) != 0) {
                    UtilityFunctions::printerr("  Failed to set parameter: ", key, " (uint32) = ", uint32_value);
                    return ERR_INVALID_PARAMETER;
                }
                UtilityFunctions::print("  Set parameter: ", key, " (uint32) = ", uint32_value);
            } else if (int64_value < 0 && int64_value >= INT32_MIN) {
                int32_t int32_value = (int32_t)int64_value;
                if (ai_set_param_i32(handle, key.utf8().get_data(), int32_value) != 0) {
                    UtilityFunctions::printerr("  Failed to set parameter: ", key, " (int32) = ", int32_value);
                    return ERR_INVALID_PARAMETER;
                }
                UtilityFunctions::print("  Set parameter: ", key, " (int32) = ", int32_value);
            } else {
                UtilityFunctions::printerr("  Parameter: ", key, " (int64) = ", int64_value, " - out of int32/uint32 range");
                return ERR_INVALID_PARAMETER;
            }
        } else if (type == Variant::FLOAT) {
            float float_value = value;
            if (ai_set_param_f32(handle, key.utf8().get_data(), float_value) != 0) {
                UtilityFunctions::printerr("  Failed to set parameter: ", key, " (float) = ", float_value);
                return ERR_INVALID_PARAMETER;
            }
            UtilityFunctions::print("  Set parameter: ", key, " (float) = ", float_value);
        } else {
            UtilityFunctions::printerr("  Parameter: ", key, " - unknown type, skipping");
            return ERR_INVALID_PARAMETER;
        }
    }

    _geometry = geometry;
    _handle = new_ai.release();
    UtilityFunctions::print("Successfully loaded AI: ", ai_name);
    return OK;
}

VARIANT_ENUM_CAST(GameStatus);
VARIANT_ENUM_CAST(MoveState);
VARIANT_ENUM_CAST(MoveDirection);

class State : public RefCounted {
   GDCLASS(State, RefCounted)

private:
    Snapshot snapshot;

public:
    State() {
        snapshot = { GAME_INACTIVE };
    }

    void update(const AI& ai) {
        ai.write_snapshot(snapshot);
    }

    int get_status() const { return snapshot.status; }
    int get_result() const { return snapshot.result; }
    int get_active_player() const { return snapshot.active_player; }
    int get_move_state() const { return snapshot.move_state; }

    Vector2i get_ball_coords() const {
        return Vector2i(snapshot.ball_coords[0], snapshot.ball_coords[1]);
    }

    PackedInt32Array get_possible_steps() const {
        PackedInt32Array result;

        result.resize(snapshot.qpossible_steps);
        for (int i = 0; i < snapshot.qpossible_steps; i++) {
            result[i] = snapshot.possible_steps[i];
        }

        return result;
    }

    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("get_status"), &State::get_status);
        ClassDB::bind_method(D_METHOD("get_result"), &State::get_result);
        ClassDB::bind_method(D_METHOD("get_active_player"), &State::get_active_player);
        ClassDB::bind_method(D_METHOD("get_ball_coords"), &State::get_ball_coords);
        ClassDB::bind_method(D_METHOD("get_move_state"), &State::get_move_state);
        ClassDB::bind_method(D_METHOD("get_possible_steps"), &State::get_possible_steps);

        ADD_PROPERTY(PropertyInfo(Variant::INT, "status"), "", "get_status");
        ADD_PROPERTY(PropertyInfo(Variant::INT, "result"), "", "get_result");
        ADD_PROPERTY(PropertyInfo(Variant::INT, "active_player"), "", "get_active_player");
        ADD_PROPERTY(PropertyInfo(Variant::VECTOR2I, "ball"), "", "get_ball_coords");
        ADD_PROPERTY(PropertyInfo(Variant::INT, "move_state"), "", "get_move_state");
        ADD_PROPERTY(PropertyInfo(Variant::PACKED_INT32_ARRAY, "possible_steps"), "", "get_possible_steps");
    }
};

class EngineExtension : public RefCounted {
    GDCLASS(EngineExtension, RefCounted)

public:
    EngineExtension() : ai(nullptr) {}

    ~EngineExtension() {
        release();
    }

    void free_ai() {
        if (ai) {
            ai->detach();
            ai = nullptr;
        }
        if (ai2) {
            ai2->detach();
            ai2 = nullptr;
        }
    }

    void release() {
        free_ai();
        geometry = nullptr;
    }

    Error new_game(
        const int width,
        const int height,
        const int goal_width,
        const int free_kick_len,
        const Dictionary &profile,
        const Variant &profile2
    ) {
        auto new_geometry = std::make_shared<StdGeometry>(width, height, goal_width, free_kick_len);
        if (!new_geometry->is_valid()) {
            return from_errno(ERR_CANT_CREATE);
        }

        auto new_ai = AI::create(get_instance_id());
        Error error = new_ai->load(new_geometry, profile);
        if (error != OK) {
            return error;
        }

        std::shared_ptr<AI> new_ai2 = nullptr;
        if (profile2.get_type() == Variant::DICTIONARY) {
            new_ai2 = AI::create(get_instance_id());
            error = new_ai2->load(new_geometry, profile2);
            if (error != OK) {
                UtilityFunctions::printerr("Failed to load AI2, error: ", error);
                return error;
            }
        } else if (profile2.get_type() != Variant::NIL) {
            UtilityFunctions::printerr("profile2 must be null or Dictionary, got type: ", profile2.get_type());
            return ERR_INVALID_PARAMETER;
        }

        release();
        geometry = std::move(new_geometry);
        ai = new_ai;
        ai2 = new_ai2;
        return OK;
    }

    Ref<State> get_game_state() {
        Ref<State> game_state;
        game_state.instantiate();
        game_state->update(*ai);
        return game_state;
    }

    Error step(int direction) {
        if (!ai) return ERR_UNCONFIGURED;

        Error err = ai->step(direction);
        if (err != OK) {
            UtilityFunctions::printerr("step: AI1 failed with error: ", err);
            return err;
        }

        if (ai2) {
            err = ai2->step(direction);
            if (err != OK) {
                UtilityFunctions::printerr("step: AI2 desync, failed with error: ", err);
                return err;
            }
        }

        return OK;
    }

    Error undo(int count = 1) {
        if (!ai) return ERR_UNCONFIGURED;

        Error err = ai->undo(count);
        if (err != OK) {
            UtilityFunctions::printerr("undo: AI1 failed with error: ", err);
            return err;
        }

        if (ai2) {
            err = ai2->undo(count);
            if (err != OK) {
                UtilityFunctions::printerr("undo: AI2 desync, failed with error: ", err);
                return err;
            }
        }

        return OK;
    }

    Error start_thinking(int player_num = 1) {
        if (player_num != 1 && player_num != 2) {
            UtilityFunctions::printerr("start_thinking: invalid player_num: ", player_num, " (must be 1 or 2)");
            return ERR_INVALID_PARAMETER;
        }

        std::shared_ptr<AI> target_ai = (player_num == 1) ? ai : ai2;
        if (!target_ai) {
            UtilityFunctions::printerr("start_thinking: AI", player_num, " not configured");
            return ERR_UNCONFIGURED;
        }

        bool ok = target_ai->go();
        if (!ok) {
            UtilityFunctions::printerr("start_thinking: AI", player_num, " is already thinking");
        }
        return ok ? OK : ERR_BUSY;
    }

    static void _bind_methods() {
        ADD_SIGNAL(MethodInfo("thinking_done", PropertyInfo(Variant::INT, "direction")));

        BIND_ENUM_CONSTANT(GAME_FAILED);
        BIND_ENUM_CONSTANT(GAME_IN_PROGRESS);
        BIND_ENUM_CONSTANT(GAME_INACTIVE);

        BIND_ENUM_CONSTANT(MOVE_STATE_INACTIVE);
        BIND_ENUM_CONSTANT(MOVE_STATE_1);
        BIND_ENUM_CONSTANT(MOVE_STATE_2);
        BIND_ENUM_CONSTANT(MOVE_STATE_3);
        BIND_ENUM_CONSTANT(MOVE_STATE_FREE_KICK);

        BIND_ENUM_CONSTANT(DIRECTION_NW);
        BIND_ENUM_CONSTANT(DIRECTION_N);
        BIND_ENUM_CONSTANT(DIRECTION_NE);
        BIND_ENUM_CONSTANT(DIRECTION_E);
        BIND_ENUM_CONSTANT(DIRECTION_SE);
        BIND_ENUM_CONSTANT(DIRECTION_S);
        BIND_ENUM_CONSTANT(DIRECTION_SW);
        BIND_ENUM_CONSTANT(DIRECTION_W);
        BIND_ENUM_CONSTANT(DIRECTION_NONE);
        BIND_ENUM_CONSTANT(QDIRECTIONS);

        ClassDB::bind_method(D_METHOD(
            "new_game", "width", "height", "goal_width", "free_kick_len", "profile", "profile2"),
            &EngineExtension::new_game);
        ClassDB::bind_method(D_METHOD("get_game_state"), &EngineExtension::get_game_state);
        ClassDB::bind_method(D_METHOD("step", "direction"), &EngineExtension::step);
        ClassDB::bind_method(D_METHOD("undo", "count"), &EngineExtension::undo, DEFVAL(1));
        ClassDB::bind_method(D_METHOD("start_thinking", "player_num"), &EngineExtension::start_thinking, DEFVAL(1));
    }

private:
    std::shared_ptr<Geometry> geometry;
    std::shared_ptr<AI> ai;
    std::shared_ptr<AI> ai2;
};

void initialize_engine_extension_module(ModuleInitializationLevel p_level) {
    if (p_level != MODULE_INITIALIZATION_LEVEL_SCENE) return;
    ClassDB::register_class<EngineExtension>();
    ClassDB::register_class<State>();
}

void uninitialize_engine_extension_module(ModuleInitializationLevel p_level) {}

extern "C" {
    GDExtensionBool GDE_EXPORT engine_extension_library_init(
        GDExtensionInterfaceGetProcAddress p_get_proc_address,
        const GDExtensionClassLibraryPtr p_library,
        GDExtensionInitialization *r_initialization
    ) {
        GDExtensionBinding::InitObject init_obj(p_get_proc_address, p_library, r_initialization);
        init_obj.register_initializer(initialize_engine_extension_module);
        init_obj.register_terminator(uninitialize_engine_extension_module);
        init_obj.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
        return init_obj.init();
    }
}
