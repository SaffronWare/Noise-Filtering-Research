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
	RenderData data = Analysis::sampleConvergence(config, 200, "C:\\Users\\aryan\\SaffronWare\\Noise-Filtering-Path-Tracing\\Analysis\\converged");

}