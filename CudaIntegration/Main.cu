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
	RenderConfig config = Setup();
	
	std::string analysispath = "C:\\Users\\aryan\\SaffronWare\\Noise-Filtering-Path-Tracing\\Analysis";
	std::string curr_render = "sphere";


	for (int i = 1; i <= 6; i++)
	{
		Analysis::sampleConvergence(config, 200, analysispath + "\\" + curr_render + "A" + std::to_string(i));
	}

	while (true) {
		for (int i = 1; i <= 6; i++)
		{
			Analysis::sampleConvergence(config, 200, analysispath + "\\" + curr_render + "B", analysispath + "\\" + curr_render + "A" + std::to_string(i) + ".coco");

			Analysis::sampleConvergence(config, 200, analysispath + "\\" + curr_render + "A", analysispath + "\\" + curr_render + "B" + std::to_string(i) + ".coco");
			std::cout << "RUNNING ANALYSIS FOR: " << curr_render << std::endl;
		}
	}

}