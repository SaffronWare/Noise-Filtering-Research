#include "Render.cuh"

#ifndef IMPORTANCE_SAMPLING
__device__ glm::vec4 sample(HitInfo info, glm::vec3 inDirOutwardFacing, uint32_t& state)
{
	return glm::vec4(randomHemisphere(state,info.n), 0.5f / MPI);
}
#else
__device__ glm::vec4 sample(HitInfo info, glm::vec3 outDirInwardFacing, uint32_t& state)
{
	glm::vec3 rnd_dir = randomHemisphere(state, info.n);

	float alpha = 0.5f;
	float beta = 0.75f;
	float gamma = 0.75f;

	float bias = 1.0f +  alpha * info.mat.clearcoat + beta * info.mat.mettalic + gamma * (1.0f - info.mat.roughness);

	// only issues arise when phi is close to 0,  so we can have some tolerance.

	glm::vec3 reflected_dir = glm::reflect(outDirInwardFacing, info.n);
	if (glm::dot(reflected_dir, rnd_dir) < 0.9999999f)
	{
	

		float phi = acosf(glm::clamp(glm::dot(rnd_dir, reflected_dir), -1.0f, 1.0f));
		
		glm::vec3 theta_comp = rnd_dir - cosf(phi) * reflected_dir;


		glm::vec3 tangeant = glm::normalize(glm::cross(glm::cross(reflected_dir, theta_comp), info.n));
		if (glm::any(glm::isnan(tangeant)) || glm::any(glm::isinf(tangeant)))
		{
			printf("tangeant is NAN\n");
		}
		float lambda = MPI / 2.0f;
		if (glm::dot(tangeant, theta_comp) < 0.0f)
		{
			tangeant = -tangeant;
		}
		
		lambda = acosf(glm::clamp(glm::dot(tangeant, reflected_dir), -1.0f, 1.0f));
		if (glm::isnan(lambda) || glm::isinf(lambda))
		{
			
			printf("lambda is NAN\n");
			printf("tx: %f, ty: %f, tz: %f\n", tangeant.x, tangeant.y, tangeant.z);
			printf("dp %f\n", glm::dot(tangeant, reflected_dir));
		}
		
		float new_phi = lambda * glm::sign(phi) * glm::pow(glm::abs(phi / lambda), bias);
		float pdf = 0.5f * sinf(phi) * glm::pow(glm::abs(lambda / phi), bias - 1.0f) / sinf(new_phi) / MPI / bias;

		if (glm::isnan(new_phi) || glm::isinf(new_phi))
		{
			printf("npi is NAN\n");
			printf("lambda %f\n", lambda);
			printf("phi %f\n", phi);
		}
		if (glm::isnan(pdf) || glm::isinf(pdf))
		{
			printf("pdf is NAN\n");
		}

		glm::vec3 new_dir = theta_comp * sinf(new_phi) / sinf(phi) + reflected_dir * cosf(new_phi);
		//printf("length: %f", glm::length(new_dir));
		return glm::vec4(new_dir, pdf);
	}
	else
	{
		// infinite probability so ideaally we need to discord this and try again?
		// ???
		return glm::vec4(reflected_dir, 10000000.0f);
	}

}
#endif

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


				glm::vec4 new_dir_and_pdf = sample(currhit, ray.direction, state);
				glm::vec3 new_dir = glm::vec3(new_dir_and_pdf.x, new_dir_and_pdf.y, new_dir_and_pdf.z);
				float pdf = new_dir_and_pdf.w;



				pixel_color += currhit.mat.emissionColor * currhit.mat.emissionStrength * current_ray_tint; // with recursion, pixelcolor = l0 + c0 * (l1 + c1 * (l2 + c2  l3 +

				current_ray_tint *= currhit.mat.BRDF(new_dir, -ray.direction, currhit.n) * glm::dot(new_dir, currhit.n) / pdf;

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