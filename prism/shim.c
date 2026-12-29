/* What Blood calls to parse with Prism. */
#define _GNU_SOURCE
#include "prism.h"
#include "prism/internal/options.h"

#include <pthread.h>
#include <setjmp.h>
#include <stddef.h>
#include <stdint.h>
#include <string.h>

/* Where a parse that cannot go on returns to. */
static _Thread_local jmp_buf give_up;

/* Prism's abort() is compiled as this. */
_Noreturn void ruby_prism_give_up(void) { longjmp(give_up, 1); }

/* And its failed assertions as this. The argument types differ between C libraries; none are read. */
#undef __assert_rtn
#undef __assert_fail
_Noreturn void ruby_prism_assert_failed(void) { longjmp(give_up, 1); }

/* Bytes of this thread's stack the parser may use. It recurses, and reports an error at the budget. */
static size_t stack_budget(void) {
    const size_t reserve = 256 * 1024;
    char here;
    uintptr_t low;
#ifdef __APPLE__
    pthread_t self = pthread_self();
    low = (uintptr_t) pthread_get_stackaddr_np(self) - pthread_get_stacksize_np(self);
#else
    pthread_attr_t attributes;
    void *base;
    size_t size;
    if (pthread_getattr_np(pthread_self(), &attributes) != 0) return 1024 * 1024;
    pthread_attr_getstack(&attributes, &base, &size);
    pthread_attr_destroy(&attributes);
    low = (uintptr_t) base;
#endif
    size_t left = (uintptr_t) &here - low;
    return left > reserve ? left - reserve : 0;
}

/* Parses and serializes. `data` is laid out as pm_options_read wants it. NULL when Prism gave up,
 * which leaks what it had allocated. */
pm_buffer_t *ruby_prism_parse(const uint8_t *source, size_t length, const uint8_t *data, size_t data_length) {
    (void) data_length;
    if (length >= UINT32_MAX || setjmp(give_up) != 0) return NULL;

    pm_options_t options = { 0 };
    pm_options_read(&options, (const char *) data);
    options.stack_budget = stack_budget();

    pm_arena_t *arena = pm_arena_new();
    pm_parser_t *parser = pm_parser_new(arena, source, length, &options);
    pm_node_t *root = pm_parse(parser);
    pm_buffer_t *buffer = pm_buffer_new();
    pm_serialize(parser, root, buffer);

    pm_parser_free(parser);
    pm_arena_free(arena);
    pm_options_cleanup(&options);
    return buffer;
}

size_t ruby_prism_length(const pm_buffer_t *buffer) { return pm_buffer_length(buffer); }

void ruby_prism_copy(const pm_buffer_t *buffer, uint8_t *out, size_t length) {
    memcpy(out, pm_buffer_value(buffer), length);
}

void ruby_prism_free(pm_buffer_t *buffer) { pm_buffer_free(buffer); }
