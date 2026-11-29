#include "Render.cuh"

void RenderData::alloc()
{
	dealloc();
	CUDA_CHECK(cudaMallocManaged(&data, 3 * width * height * sizeof(float)));
}

void RenderData::dealloc()
{
	if (data != nullptr)
	{
		CUDA_CHECK(cudaFree(data));
	}
	data = nullptr;
}

RenderData::RenderData() {}

RenderData::~RenderData()
{
	dealloc();
}

RenderData::RenderData(RenderData&& other)
{
	width = other.width;
	height = other.height;
	data = other.data;
	other.data = nullptr;

}

RenderData& RenderData::operator=(RenderData&& other)
{
	width = other.width;
	height = other.height;
	data = other.data;
	other.data = nullptr;
	return *this;
}

__global__ void renderPassKernel(float* data, RenderConfig config, uint32_t seed, int frame, float* prev)
{
	

	int width = config.width;
	int height = config.height;
	int ix = blockIdx.x * blockDim.x + threadIdx.x;
	int iy = blockIdx.y * blockDim.y + threadIdx.y;

	uint32_t state = 7712985 * seed + 9174512 * ix + 1259230 * iy;

	Ray ray;

	// cannot do recursion anymore ll.


	if (ix < width && iy < height)
	{
		int widx = ix + iy * width;

		
		float prev_red = 0.0f;
		float prev_green = 0.0f;
		float prev_blue = 0.0f;
		if (prev == nullptr || frame == 0)
		{

			prev = nullptr;
			frame = 0;
		}
		else
		{
			prev_red = frame * prev[3 * widx];
			prev_green = frame * prev[3 * widx + 1];
			prev_blue = frame * prev[3 * widx + 2];
		}
		

		float u = (ix - 0.5f * (width - 1)) / (float)(height - 1);
		float v = (float)(iy) / (float)(height - 1) - 0.5f;

		ray = config.cam.shootRay(glm::vec2(u, v));
		Ray init = ray;

		glm::vec3 pixel_color = glm::vec3(0);

		HitInfo currhit;
		
		for (int j = 0; j < STEPS_PER_PASS; j++)
		{
			glm::vec3 current_ray_tint = glm::vec3(1);
			for (int i = 0; i < MAX_TRACE_STEPS; i++)
			{
				currhit = config.scene.getHit(ray);

				if (!currhit.hit)
				{
					break;
				}

				if (glm::dot(currhit.n, ray.direction) > 0.0f)
				{
					currhit.n *= -1.0f;
				}


				glm::vec3 new_dir = randomHemisphere(state, currhit.n);


				pixel_color += currhit.mat.emissionColor * currhit.mat.emissionStrength * current_ray_tint; // with recursion, pixelcolor = l0 + c0 * (l1 + c1 * (l2 + c2  l3 +

				current_ray_tint *= currhit.mat.BRDF(new_dir, -ray.direction, currhit.n) * glm::dot(new_dir, currhit.n) * (2.0f * MPI);

				ray.direction = new_dir;
				ray.position = currhit.p + currhit.n * 0.00001f;

			}
			ray = init;
		}
		pixel_color /= (float)(STEPS_PER_PASS);
		data[3 * widx + 0] =( prev_red + pixel_color.x) / ((float)frame + 1.0f);
		data[3 * widx + 1] =( prev_green + pixel_color.y) / ((float)frame + 1.0f);
		data[3 * widx + 2] =( prev_blue + pixel_color.z) / ((float)frame + 1.0f);
	}
}




RenderData render(RenderConfig config, int frame, RenderData* prev)
{

	float* pdata = nullptr;
	if (prev != nullptr)
	{
		pdata = prev->data;
	}

	RenderData data;
	data.width = config.width;
	data.height = config.height;
	data.alloc();

	const static int num_threads_per_block_x = 16;
	const static int num_threads_per_block_y = 16;

	dim3 threads(num_threads_per_block_x, num_threads_per_block_y);
	dim3 blocks((config.width + num_threads_per_block_x - 1) / num_threads_per_block_x,
		(config.height + num_threads_per_block_y - 1) / num_threads_per_block_y);


	
	renderPassKernel <<<blocks, threads>>> (data.data, config, rand(), frame, pdata);
	CUDA_CHECK(cudaGetLastError());
	CUDA_CHECK(cudaDeviceSynchronize());


	return data;

}