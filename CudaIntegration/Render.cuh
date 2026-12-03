#pragma once
#include "config.h"
#include "Camera.cuh"
#include "Scene.cuh"
#include "CudaRand.cuh"

#include <cstdlib>

#define MAX_TRACE_STEPS 10
#define STEPS_PER_PASS 10000
#define IMPORTANCE_SAMPLING 


//#define SAMPLING_DEBUG

struct RenderData
{
	unsigned int width;
	unsigned int height;
	float* data = nullptr;


	RenderData();
	~RenderData();
	RenderData(RenderData&& other);
	RenderData& operator=(RenderData&& other);
	RenderData(const RenderData& other) = delete;
	RenderData& operator=(const RenderData& other) = delete;

	void alloc();
	void dealloc();
};

struct RenderConfig
{
	int width;
	int height;
	Camera cam;
	Scene scene;
};

__global__ void renderPassKernel(RenderData* data, RenderConfig config, uint32_t seed, int frame, float* prev);
__device__ glm::vec4 sample(HitInfo info, glm::vec3 inDirOutwardFacing, uint32_t& state);

RenderData render(RenderConfig config, int frame = 0, RenderData* prev = nullptr);