#include <stdint.h>
void *voxel_engine_create(void *,uint32_t,uint32_t,uint32_t);
int32_t voxel_engine_resize(void *,uint32_t,uint32_t);
int32_t voxel_engine_rotate(void *,float,float);
int32_t voxel_engine_set_active(void *,uint8_t);
int32_t voxel_engine_render(void *);
void voxel_engine_destroy(void *);
