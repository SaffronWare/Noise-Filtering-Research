#include "config.h"
#include <cmath>
#include <iostream>
#include "Render.cuh"
#include "Export.h"
#include "Analysis.h"
#include "Setup.h"
#include <ctime>

int main()
{

	std::srand(static_cast<unsigned int>(std::time(nullptr)));
	
	std::string analysispath = "C:\\Users\\aryan\\SaffronWare\\Noise-Filtering-Path-Tracing\\Analysis";
	std::string curr_render = "sphere";

	std::vector<RenderConfig> configs = {};
	configs.reserve(6);
	

	for (int i = 1; i <= 6; i++)
	{
		configs.push_back(Setup(i));
		Analysis::sampleConvergence(configs[i-1], 200, analysispath + "\\" + curr_render + "A" + std::to_string(i));
	}

	while (true) {
		for (int i = 1; i <= 6; i++)
		{
			std::cout << "RUNNING ANALYSIS FOR: " << curr_render << std::to_string(i) << std::endl;

			Analysis::sampleConvergence(configs[i-1], 200, analysispath + "\\" + curr_render + "B" + std::to_string(i), analysispath + "\\" + curr_render + "A" + std::to_string(i) + ".coco");

			Analysis::sampleConvergence(configs[i-1], 200, analysispath + "\\" + curr_render + "A" + std::to_string(i), analysispath + "\\" + curr_render + "B" + std::to_string(i) + ".coco");
		}
	}

}