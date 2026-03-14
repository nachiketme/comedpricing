//
//  ComedPricingWidgetBundle.swift
//  ComedPricingWidget
//
//  Created by Nachiket Deshpande on 3/13/26.
//

import WidgetKit
import SwiftUI

@main
struct ComedPricingWidgetBundle: WidgetBundle {
    var body: some Widget {
        ComedPricingWidget()
        ComedPricingWidgetControl()
        ComedPricingWidgetLiveActivity()
    }
}
