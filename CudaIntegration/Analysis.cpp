#include "Analysis.h"


float Analysis::ComputeSSE(const RenderData& render, const RenderData& groundTruth)
{
	float SSE = 0.0f;

	for (int i = 0; i < render.width * render.height; i++)
	{
		float er = (groundTruth.data[3 * i + 0] - render.data[3 * i + 0]);

		float gr = (groundTruth.data[3 * i + 1] - render.data[3 * i + 1]);

		float br = (groundTruth.data[3 * i + 2] - render.data[3 * i + 2]);

		SSE += er * er + gr * gr + br * br;

	}

	return std::sqrtf(SSE / 3.0f / (float)(render.width * render.height));
}

RenderData Analysis::sampleConvergence(RenderConfig config, unsigned int max_iter,  std::string path, std::string previous)
{
	std::ofstream outFile(path + ".txt");

	if (outFile.is_open())
	{

		int curr_weight = 1;
		RenderData prev;
		if (previous != "")
		{
			prev = Exporter::loadOldRender(previous);
			curr_weight = Exporter::loadOldRenderWeight(previous);

		}
		else
		{

			prev = render(config, 0, nullptr);
		}
		float SSE = 0.0f;
		outFile << "-----RENDER ANALYSIS-----" << std::endl;
		outFile << "SPP SSE\n";
		std::cout << "----ANALYSIS BEGUN---" << std::endl;

		std::vector<RenderData> pastRenders = {};

		for (int i = 1; i < max_iter; i++)
		{

			std::cout << "----------------------\n PROGRESS " << 100.0f * i / (float)(max_iter-1) << "%" << "\n";
			outFile << (i + curr_weight) * STEPS_PER_PASS << " ";
			RenderData curr = render(config, i + curr_weight - 1, &prev);
			std::cout << "COMPUTED RENDER" << std::endl;
			SSE = Analysis::ComputeSSE(curr, prev);
			std::cout << "COMPUTED SSE: " << SSE << std::endl;

			pastRenders.push_back(std::move(prev));
			prev = std::move(curr);
			outFile << SSE << std::endl;

			if (SSE < 10e-8f)
			{
				//outFile << "RENDER CONVERGED" << std::endl;
				//break;
			}
		}
		outFile << "DONE STEPS\n";

		unsigned int i = curr_weight;
		for (RenderData& output : pastRenders)
		{
			outFile << STEPS_PER_PASS * i << " " << Analysis::ComputeSSE(output, prev) << "\n";
			i += 1;
		}

		Exporter::RenderToPPM(prev, path + "render.ppm", (max_iter + curr_weight - 1) * STEPS_PER_PASS, path + ".coco");

		return prev;

	}
	else
	{
		std::cerr << "Cant open ts\n!";
		// nun for now
	}
}