#pragma once

#include <string>
#include <ostream>
#include <fstream>
#include <iostream>
#include <stdexcept>

#include "Render.cuh"
#include "Export.h"



namespace Analysis
{
	float ComputeSSE(const RenderData& render, const RenderData& groundTruth);

	RenderData sampleConvergence(RenderConfig config, unsigned int max_iter = 1000, std::string path = "", std::string previous = "");
}